/// For tests of what federates: a [MemoryFederationStore] in place of a
/// database, and a [TestNetwork] in place of the internet.
library;

import 'package:halkyone_federation/halkyone_federation.dart';

/// Servers reaching each other within a test, each by its host.
final class TestNetwork() implements FederationTransport {
  /// What answers at each host, `one.example`; a host without is
  /// unreachable.
  final Map<String, Future<HttpAnswer> Function(HttpMessage request)> hosts =
      {};

  /// Every request sent, in order.
  final List<HttpMessage> sent = [];

  @override
  Future<HttpAnswer> send(HttpMessage request) async {
    sent.add(request);
    final host = hosts[request.authority];
    if (host == null) {
      throw TransportException('${request.authority} is unreachable.');
    }
    return await host(request);
  }

  /// Has [server] answer at its own address, in contexts of [context].
  void add<C>(FederationServer<C> server, C Function() context) {
    hosts[authorityOf(server.addresses.origin)] = (request) async =>
        await server.handle(context(), request) ?? HttpAnswer(404);
  }
}

class _Waiting(
  final OutgoingActivity activity,
  final DeliveryTarget target,
  final String? orderingKey,
  var DateTime due,
  final int id,
) {
  int attempts = 0;

  /// Whom it goes to, to compare by.
  Uri get to => switch (target) {
    ToInbox(:final inbox) => inbox,
    ToActor(:final actor) => actor,
  };
}

/// A [FederationStore] in memory, for tests alone: nothing written is taken
/// back where an action fails, but for what was received.
final class MemoryFederationStore<C>() implements FederationStore<C> {
  final _identities = <String, ActorIdentity>{};
  final _actors = <Uri, CachedActor>{};
  final _followers = <(String, Uri), Follow>{};
  final _following = <(String, Uri), Follow>{};
  final _activities = <OutgoingActivity>[];
  var _waiting = <_Waiting>[];
  final _received = <(Uri, String), DateTime>{};
  final _blocked = <String>{};
  var _nextId = 0;

  /// How many deliveries wait.
  int get waiting => _waiting.length;

  @override
  Future<R> atomically<R>(
    C context,
    Future<R> Function(C context) action,
  ) async {
    final received = {..._received};
    try {
      return await action(context);
    } on Object {
      _received
        ..clear()
        ..addAll(received);
      rethrow;
    }
  }

  @override
  Future<ActorIdentity?> identity(C context, String identifier) async =>
      _identities[identifier];

  @override
  Future<ActorIdentity> addIdentity(
    C context,
    String identifier,
    ActorKeys keys,
  ) async => _identities[identifier] ??= (keys: keys, isDeleted: false);

  @override
  Future<bool> replaceKeys(
    C context,
    String identifier,
    ActorKeys keys,
  ) async {
    if (_identities[identifier] case null || (isDeleted: true, keys: _)) {
      return false;
    }
    _identities[identifier] = (keys: keys, isDeleted: false);
    return true;
  }

  @override
  Future<Set<String>> identifiers(C context) async => {
    for (final MapEntry(:key, :value) in _identities.entries)
      if (!value.isDeleted) key,
  };

  @override
  Future<void> deleteIdentity(
    C context,
    String identifier, {
    required String last,
  }) async {
    _identities[identifier] = (
      keys: _identities[identifier]!.keys,
      isDeleted: true,
    );
    _followers.removeWhere((key, _) => key.$1 == identifier);
    _following.removeWhere((key, _) => key.$1 == identifier);
    _forget(
      (activity) => activity.sender == identifier && activity.id != last,
    );
  }

  void _forget(bool Function(OutgoingActivity activity) test) {
    _activities.removeWhere(test);
    _waiting.removeWhere((waiting) => test(waiting.activity));
  }

  @override
  Future<CachedActor?> remoteActor(C context, Uri id) async => _actors[id];

  @override
  Future<void> saveRemoteActor(
    C context,
    RemoteActor actor, {
    required DateTime fetchedAt,
  }) async => _actors[actor.id] = (actor: actor, fetchedAt: fetchedAt);

  @override
  Future<void> expireRemoteActor(C context, Uri id) async {
    if (_actors[id] case (:final actor, fetchedAt: _)) {
      _actors[id] = (actor: actor, fetchedAt: DateTime.utc(1970));
    }
  }

  @override
  Future<void> forgetRemoteActor(C context, Uri id) async {
    _actors.remove(id);
    _followers.removeWhere((key, _) => key.$2 == id);
    _following.removeWhere((key, _) => key.$2 == id);
  }

  @override
  Future<Follow?> follower(C context, String identifier, Uri remote) async =>
      _followers[(identifier, remote)];

  @override
  Future<Follow?> followerByActivity(
    C context,
    Uri activity,
    Uri remote,
  ) async => _followers.values
      .where(
        (follow) => follow.activity == activity && follow.remote == remote,
      )
      .firstOrNull;

  @override
  Future<void> saveFollower(C context, Follow follow) async =>
      _followers[(follow.identifier, follow.remote)] = follow;

  @override
  Future<void> removeFollower(
    C context,
    String identifier,
    Uri remote,
  ) async => _followers.remove((identifier, remote));

  @override
  Future<List<Follow>> followers(
    C context,
    String identifier, {
    required bool isAccepted,
    required int limit,
    Uri? after,
  }) async {
    final found = [
      for (final follow in _followers.values)
        if (follow.identifier == identifier &&
            follow.isAccepted == isAccepted &&
            (after == null || '${follow.remote}'.compareTo('$after') > 0))
          follow,
    ]..sort((a, b) => '${a.remote}'.compareTo('${b.remote}'));
    return found.take(limit).toList();
  }

  @override
  Future<List<FollowerOfSome>> followersOfSome(
    C context,
    Set<String> identifiers, {
    required int limit,
    Uri? after,
  }) async {
    final follows = <Uri, Set<String>>{};
    for (final follow in _followers.values) {
      if (follow.isAccepted &&
          identifiers.contains(follow.identifier) &&
          (after == null || '${follow.remote}'.compareTo('$after') > 0)) {
        (follows[follow.remote] ??= {}).add(follow.identifier);
      }
    }
    final remotes = follows.keys.toList()..sort((a, b) => '$a'.compareTo('$b'));
    return [
      for (final remote in remotes.take(limit))
        (actor: _actors[remote]!.actor, follows: follows[remote]!),
    ];
  }

  @override
  Future<int> followerCount(C context, String identifier) async => _followers
      .values
      .where((follow) => follow.identifier == identifier && follow.isAccepted)
      .length;

  @override
  Future<Set<Uri>> followerInboxes(C context, String identifier) async => {
    for (final follow in _followers.values)
      if (follow.identifier == identifier && follow.isAccepted)
        if (_actors[follow.remote]?.actor case final actor?)
          actor.sharedInbox ?? actor.inbox,
  };

  @override
  Future<Follow?> following(C context, String identifier, Uri remote) async =>
      _following[(identifier, remote)];

  @override
  Future<Follow?> followingByActivity(C context, Uri activity) async =>
      _following.values
          .where((follow) => follow.activity == activity)
          .firstOrNull;

  @override
  Future<void> saveFollowing(C context, Follow follow) async =>
      _following[(follow.identifier, follow.remote)] = follow;

  @override
  Future<void> removeFollowing(
    C context,
    String identifier,
    Uri remote,
  ) async => _following.remove((identifier, remote));

  @override
  Future<Set<String>> localFollowersOf(C context, Uri remote) async => {
    for (final follow in _following.values)
      if (follow.remote == remote && follow.isAccepted) follow.identifier,
  };

  @override
  Future<int> followingCount(C context, String identifier) async => _following
      .values
      .where((follow) => follow.identifier == identifier && follow.isAccepted)
      .length;

  @override
  Future<Set<Uri>> followedBy(C context, String identifier) async => {
    for (final follow in _following.values)
      if (follow.identifier == identifier) follow.remote,
  };

  @override
  Future<bool> addReceived(
    C context,
    Uri activity, {
    required String inbox,
    required DateTime now,
    bool isPassedOn = false,
  }) async {
    if (isPassedOn
        ? _received.keys.any((each) => each.$1 == activity)
        : _received.containsKey((activity, inbox))) {
      return false;
    }
    _received[(activity, inbox)] = now;
    return true;
  }

  @override
  Future<void> addOutgoing(
    C context,
    OutgoingActivity activity, {
    required Iterable<DeliveryTarget> targets,
    required DateTime now,
    String? orderingKey,
  }) async {
    _activities.add(activity);
    for (final target in targets) {
      _waiting.add(_Waiting(activity, target, orderingKey, now, _nextId++));
    }
  }

  @override
  Future<OutgoingActivity?> publicActivity(C context, String id) async =>
      _activities
          .where(
            (activity) =>
                activity.id == id &&
                activity.isPublic &&
                !(_identities[activity.sender]?.isDeleted ?? false),
          )
          .firstOrNull;

  Iterable<OutgoingActivity> _publicOf(String sender) => _activities.reversed
      .where((activity) => activity.sender == sender && activity.isPublic);

  @override
  Future<List<OutgoingActivity>> outbox(
    C context,
    String sender, {
    required int limit,
    String? before,
  }) async =>
      _publicOf(sender)
          .skipWhile((activity) => before != null && activity.id != before)
          .skip(before == null ? 0 : 1)
          .take(limit)
          .toList();

  @override
  Future<int> outboxCount(C context, String sender) async =>
      _publicOf(sender).length;

  @override
  Future<void> forgetActivities(
    C context,
    String sender, {
    Uri? object,
    String? id,
  }) async => _forget(
    (activity) =>
        activity.sender == sender &&
        ((object != null && activity.object == object) || activity.id == id),
  );

  @override
  Future<List<Delivery>> claimDeliveries(
    C context, {
    required DateTime now,
    required Duration lease,
    required int limit,
  }) async {
    final due = [
      for (final waiting in _waiting)
        if (!waiting.due.isAfter(now) &&
            !_waiting.any(
              (other) =>
                  other.id < waiting.id &&
                  other.orderingKey != null &&
                  other.orderingKey == waiting.orderingKey &&
                  other.to == waiting.to,
            ))
          waiting,
    ].take(limit).toList();
    for (final waiting in due) {
      waiting.due = now.add(lease);
    }
    return [
      for (final waiting in due)
        Delivery(
          id: waiting.id,
          sender: waiting.activity.sender,
          json: waiting.activity.json,
          target: waiting.target,
          attempts: waiting.attempts,
        ),
    ];
  }

  @override
  Future<void> finishDelivery(C context, Delivery delivery) async =>
      _waiting.removeWhere((waiting) => waiting.id == delivery.id);

  @override
  Future<void> retryDelivery(
    C context,
    Delivery delivery,
    DateTime at,
  ) async {
    for (final waiting in _waiting) {
      if (waiting.id == delivery.id) {
        waiting
          ..due = at
          ..attempts += 1;
      }
    }
  }

  @override
  Future<Set<String>> blockedAmong(C context, Set<String> domains) async =>
      _blocked.intersection(domains);

  @override
  Future<List<String>> blockedDomains(C context) async =>
      _blocked.toList()..sort();

  @override
  Future<void> blockDomain(C context, String domain) async {
    _blocked.add(domain);
    bool isOf(Uri uri) => blockableNames(uri).contains(domain);
    _actors.removeWhere((id, _) => isOf(id));
    _followers.removeWhere((key, _) => isOf(key.$2));
    _following.removeWhere((key, _) => isOf(key.$2));
    _waiting = [
      for (final waiting in _waiting)
        if (!isOf(waiting.to)) waiting,
    ];
  }

  @override
  Future<void> unblockDomain(C context, String domain) async =>
      _blocked.remove(domain);

  @override
  Future<void> prune(
    C context, {
    required DateTime receivedBefore,
    required DateTime actorsBefore,
  }) async {
    _received.removeWhere((_, moment) => moment.isBefore(receivedBefore));
    _activities.removeWhere(
      (activity) =>
          !activity.isPublic &&
          !_waiting.any((waiting) => waiting.activity.id == activity.id),
    );
    for (final MapEntry(key: identifier, value: identity)
        in _identities.entries.toList()) {
      if (identity.isDeleted &&
          !_activities.any((activity) => activity.sender == identifier)) {
        _identities[identifier] = (keys: null, isDeleted: true);
      }
    }
    _actors.removeWhere(
      (id, cached) =>
          cached.fetchedAt.isBefore(actorsBefore) &&
          ![
            ..._followers.keys,
            ..._following.keys,
          ].any((key) => key.$2 == id),
    );
  }
}
