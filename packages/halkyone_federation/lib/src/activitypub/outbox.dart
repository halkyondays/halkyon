import 'dart:math';

import 'package:clock/clock.dart';
import 'package:halkyone_federation/src/activitypub/addresses.dart';
import 'package:halkyone_federation/src/activitypub/documents.dart';
import 'package:halkyone_federation/src/activitypub/federation_client.dart';
import 'package:halkyone_federation/src/activitypub/identities.dart';
import 'package:halkyone_federation/src/activitypub/remote_actors.dart';
import 'package:halkyone_federation/src/activitypub/store.dart';
import 'package:halkyone_federation/src/net/http_message.dart';
import 'package:halkyone_federation/src/net/transport.dart';
import 'package:halkyone_federation/src/signatures/object_proof.dart';

/// Whom an activity is for.
final class Audience {
  /// Everyone: anyone may read it, the sender's followers are sent it, and so
  /// are [actors], those it answers or mentions.
  const new public({this.actors = const {}, this.followersOf = const {}})
    : isPublic = true,
      _toFollowers = true;

  /// The sender's followers, and [actors].
  const new followers({this.actors = const {}})
    : followersOf = const {},
      isPublic = false,
      _toFollowers = true;

  /// [actors] alone.
  const new only(this.actors)
    : followersOf = const {},
      isPublic = false,
      _toFollowers = false;

  final bool isPublic;

  final bool _toFollowers;

  /// Actors of other servers it is sent to by name.
  final Set<Uri> actors;

  /// Local actors whose followers it is sent to as well, without its saying
  /// so: those of the groups that boosted a post, who have it, when it is
  /// changed or deleted.
  final Set<String> followersOf;

  /// The same, and [others].
  Audience including(Set<Uri> others) {
    final all = {...actors, ...others};
    return isPublic
        ? Audience.public(actors: all, followersOf: followersOf)
        : _toFollowers
        ? Audience.followers(actors: all)
        : Audience.only(all);
  }

  /// How an object or activity of whoever has [followers] says so.
  Map<String, Object?> addressing(Uri followers) {
    final named = [for (final actor in actors) '$actor'];
    return isPublic
        ? {
            'to': ['$publicAudience'],
            'cc': ['$followers', ...named],
          }
        : _toFollowers
        ? {
            'to': ['$followers'],
            'cc': named,
          }
        : {'to': named, 'cc': <String>[]};
  }
}

/// How a server retries what it couldn't deliver: ten times over about two
/// days, as others do.
const maxDeliveryAttempts = 10;

/// The longest wait between two attempts.
const maxDeliveryDelay = Duration(hours: 12);

/// The activities of this server's actors, and their way to other servers.
final class Outbox<C>({
  required final FederationAddresses _addresses,
  required final FederationStore<C> _store,
  required final FederationClient _client,
  required final Identities<C> _identities,
  required final RemoteActors<C> _remoteActors,
  required final void Function(C context, String message) _log,

  /// Told once something waits to be delivered.
  var void Function()? onQueued,
}) {
  static final _random = Random.secure();

  /// How long an attempt may take before another worker takes it over.
  static const _lease = Duration(minutes: 5);

  /// A new activity's ID: when, then 80 random bits, so that nobody finds
  /// one by trying.
  static String newId() {
    final moment = clock
        .now()
        .millisecondsSinceEpoch
        .toRadixString(16)
        .padLeft(12, '0');
    final random = [
      for (var i = 0; i < 10; i++)
        _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
    return '$moment$random';
  }

  /// See `FederationServer.publish`. Without [isShown] it is only sent, and
  /// goes once it is: neither in the outbox nor to be read at its address,
  /// though it may be for everyone.
  Future<Uri> publish(
    C context, {
    required String sender,
    required String type,
    required Object object,
    required Audience audience,
    List<Object?> terms = const [],
    String? orderingKey,
    bool isShown = true,
  }) async {
    final about = uriOf(object is Uri ? '$object' : object);
    final Object said;
    switch (object) {
      case Uri():
        if (about == null) {
          throw ArgumentError.value(object, 'object', 'Not a web address');
        }
        said = '$object';
      case Map<String, Object?>():
        said = object;
      default:
        throw ArgumentError.value(object, 'object', 'Neither JSON nor a Uri');
    }
    final isOfOwn = const {'Create', 'Update', 'Delete'}.contains(type);
    if (isOfOwn && (about == null || !isSameOrigin(about, _addresses.origin))) {
      throw ArgumentError.value(
        object,
        'object',
        "$type needs an object at an address of this server's own",
      );
    }
    final addressing = audience.addressing(_addresses.followers(sender));
    final actor = '${_addresses.actor(sender)}';
    final json = {
      'type': type,
      'actor': actor,
      'published': timestamp(clock.now()),
      ...addressing,
      'object': said is Map<String, Object?> && isOfOwn && type != 'Delete'
          ? {'attributedTo': actor, ...addressing, ...said}
          : said,
    };
    return await _store.atomically(context, (context) async {
      if (type == 'Delete' || type == 'Undo') {
        // What is taken back is neither shown nor sent any more.
        await _store.forgetActivities(
          context,
          sender,
          object: about,
          id: about == null ? null : _activityAt(about),
        );
      }
      return await send(
        context,
        sender: sender,
        json: json,
        terms: terms,
        isPublic: audience.isPublic && isShown,
        object: about,
        orderingKey: orderingKey ?? about?.toString(),
        targets: {
          if (audience._toFollowers)
            for (final inbox in await _store.followerInboxes(context, sender))
              ToInbox(inbox),
          for (final other in audience.followersOf)
            for (final inbox in await _store.followerInboxes(context, other))
              ToInbox(inbox),
          for (final actor in audience.actors)
            if (await _remoteActors.mayAsk(context, actor)) ToActor(actor),
        },
      );
    });
  }

  /// Gives [json] an address, signs it as [sender], keeps it and queues it
  /// for [targets]; its address.
  Future<Uri> send(
    C context, {
    required String sender,
    required Map<String, Object?> json,
    required Iterable<DeliveryTarget> targets,
    String? id,
    List<Object?> terms = const [],
    bool isPublic = false,
    Uri? object,
    String? orderingKey,
  }) async {
    final identity = await _identities.of(context, sender);
    if (identity.isDeleted) {
      throw StateError('The actor $sender is deleted.');
    }
    final name = id ?? newId();
    final address = _addresses.activity(name);
    final signed = await withProof(
      {
        '@context': [activityStreamsContext, dataIntegrityContext, ...terms],
        'id': '$address',
        ...json,
      },
      verificationMethod: _addresses.ed25519Key(sender),
      key: identity.ed25519,
      now: clock.now(),
    );
    await _store.addOutgoing(
      context,
      OutgoingActivity(
        id: name,
        sender: sender,
        json: signed,
        isPublic: isPublic,
        object: object,
      ),
      targets: targets,
      now: clock.now(),
      orderingKey: orderingKey,
    );
    if (targets.isNotEmpty) {
      onQueued?.call();
    }
    return address;
  }

  /// Delivers what is due, at most [limit] at once, each in a context of its
  /// own that [run] gives; how many were tried.
  Future<int> deliverDue(
    Future<void> Function(Future<void> Function(C context) action) run, {
    required int limit,
  }) async {
    var deliveries = <Delivery>[];
    await run((context) async {
      deliveries = await _store.claimDeliveries(
        context,
        now: clock.now(),
        lease: _lease,
        limit: limit,
      );
    });
    await Future.wait([
      for (final delivery in deliveries)
        run((context) => _deliver(context, delivery)),
    ]);
    return deliveries.length;
  }

  Future<void> _deliver(C context, Delivery delivery) async {
    Duration? wait;
    String problem;
    try {
      final inbox = switch (delivery.target) {
        ToInbox(:final inbox) => inbox,
        ToActor(:final actor) => (await _remoteActors.actor(
          context,
          actor,
        )).inbox,
      };
      if (!await _remoteActors.mayAsk(context, inbox)) {
        return await _store.finishDelivery(context, delivery);
      }
      final answer = await _client.deliver(
        delivery.json,
        inbox: inbox,
        signer: await _identities.signer(context, delivery.sender),
      );
      if (answer.status >= 200 && answer.status < 300) {
        return await _store.finishDelivery(context, delivery);
      }
      problem = '$inbox answered ${answer.status}';
      if (answer.status < 500 &&
          !const {401, 408, 429}.contains(answer.status)) {
        // It won't take this one, whenever it is asked.
        _log(context, 'Not delivered: $problem.');
        return await _store.finishDelivery(context, delivery);
      }
      if (int.tryParse(answer.headers['retry-after'] ?? '') case final after?
          when after > 0) {
        wait = Duration(seconds: after);
      }
    } on TransportException catch (error) {
      if (error.isRefused) {
        _log(context, 'Not delivered: $error');
        return await _store.finishDelivery(context, delivery);
      }
      problem = '$error';
    } on FetchException catch (error) {
      if (error.failure != FetchFailure.unavailable) {
        _log(context, 'Not delivered: $error');
        return await _store.finishDelivery(context, delivery);
      }
      problem = '$error';
    }
    if (delivery.attempts + 1 >= maxDeliveryAttempts) {
      _log(context, 'Given up after $maxDeliveryAttempts attempts: $problem.');
      return await _store.finishDelivery(context, delivery);
    }
    final delay = deliveryDelay(delivery.attempts, _random.nextDouble());
    final longest = wait == null || wait < delay ? delay : wait;
    await _store.retryDelivery(
      context,
      delivery,
      clock.now().add(
        longest > maxDeliveryDelay ? maxDeliveryDelay : longest,
      ),
    );
  }

  String? _activityAt(Uri uri) => switch (uri.pathSegments) {
    ['ap', 'activities', final id] when isSameOrigin(uri, _addresses.origin) =>
      id,
    _ => null,
  };
}

/// [moment] as the fediverse writes it, to the second.
String timestamp(DateTime moment) =>
    '${moment.toUtc().toIso8601String().split('.').first}Z';

/// How long to wait after the attempt following [attempts] others: a minute,
/// three times as long after each, [maxDeliveryDelay] at most, and up to a
/// fifth more by [chance] (0 to 1), so that a server coming back isn't asked
/// by everything at once.
Duration deliveryDelay(int attempts, double chance) {
  final delay = const Duration(minutes: 1) * pow(3, min(attempts, 8));
  return (delay > maxDeliveryDelay ? maxDeliveryDelay : delay) *
      (1 + chance / 5);
}
