import 'package:halkyone_federation/src/activitypub/addresses.dart';
import 'package:halkyone_federation/src/activitypub/documents.dart';
import 'package:halkyone_federation/src/activitypub/inbox.dart';
import 'package:halkyone_federation/src/activitypub/local_actors.dart';
import 'package:halkyone_federation/src/activitypub/outbox.dart';
import 'package:halkyone_federation/src/activitypub/remote_actors.dart';
import 'package:halkyone_federation/src/activitypub/store.dart';

/// Who follows whom, both ways, and what other servers' activities change
/// about it.
final class Follows<C>({
  required final FederationAddresses _addresses,
  required final FederationStore<C> _store,
  required final LocalActors<C> _actors,
  required final RemoteActors<C> _remoteActors,
  required final Outbox<C> _outbox,
}) {
  /// Has [identifier] ask to follow [remote].
  Future<void> follow(C context, String identifier, Uri remote) async {
    // Read first, so that a wrong address fails here and not in the queue.
    final actor = await _remoteActors.actor(context, remote);
    await _store.atomically(context, (context) async {
      final before = await _store.following(context, identifier, remote);
      if (before?.isAccepted ?? false) {
        return;
      }
      final id = Outbox.newId();
      final activity = _addresses.activity(id);
      await _store.saveFollowing(
        context,
        Follow(
          identifier: identifier,
          remote: remote,
          activity: activity,
          isAccepted: false,
        ),
      );
      await _outbox.send(
        context,
        sender: identifier,
        id: id,
        json: {
          'type': 'Follow',
          'actor': '${_addresses.actor(identifier)}',
          'object': '$remote',
          'to': ['$remote'],
        },
        targets: [ToInbox(actor.inbox)],
        orderingKey: _orderingKey(identifier, remote),
      );
    });
  }

  /// Has [identifier] follow [remote] no longer.
  Future<void> unfollow(C context, String identifier, Uri remote) =>
      _store.atomically(context, (context) async {
        final follow = await _store.following(context, identifier, remote);
        if (follow == null) {
          return;
        }
        await _store.removeFollowing(context, identifier, remote);
        await _outbox.send(
          context,
          sender: identifier,
          json: {
            'type': 'Undo',
            'actor': '${_addresses.actor(identifier)}',
            'to': ['$remote'],
            'object': {
              'id': '${follow.activity}',
              'type': 'Follow',
              'actor': '${_addresses.actor(identifier)}',
              'object': '$remote',
            },
          },
          targets: [ToActor(remote)],
          orderingKey: _orderingKey(identifier, remote),
        );
      });

  /// Answers [remote], who asked to follow [identifier]: [isAccepted], or
  /// not, also once accepted before.
  Future<void> answer(
    C context,
    String identifier,
    Uri remote, {
    required bool isAccepted,
  }) => _store.atomically(context, (context) async {
    final follow = await _store.follower(context, identifier, remote);
    if (follow == null || (isAccepted && follow.isAccepted)) {
      return;
    }
    if (!isAccepted) {
      await _store.removeFollower(context, identifier, remote);
    }
    await _answer(context, follow, isAccepted: isAccepted);
  });

  Future<void> _answer(
    C context,
    Follow follow, {
    required bool isAccepted,
  }) async {
    final Follow(:identifier, :remote, :activity) = follow;
    if (isAccepted) {
      await _store.saveFollower(
        context,
        Follow(
          identifier: identifier,
          remote: remote,
          activity: activity,
          isAccepted: true,
        ),
      );
    }
    await _outbox.send(
      context,
      sender: identifier,
      json: {
        'type': isAccepted ? 'Accept' : 'Reject',
        'actor': '${_addresses.actor(identifier)}',
        'to': ['$remote'],
        'object': {
          'id': '$activity',
          'type': 'Follow',
          'actor': '$remote',
          'object': '${_addresses.actor(identifier)}',
        },
      },
      targets: [ToActor(remote)],
      orderingKey: _orderingKey(identifier, remote),
    );
  }

  /// Does what [received] means for follows and for the actors known, before
  /// the host's own listener hears of it.
  Future<void> apply(C context, ReceivedActivity received) async {
    final ReceivedActivity(:senderId, :sender, :objectId) = received;
    switch (received.type) {
      case 'Follow' when sender != null && objectId != null:
        await _followed(context, received.activity.id!, sender, objectId);
      case 'Undo':
        final undone = received.object;
        final followed = undone?.type == 'Follow'
            ? _localAt(undone!.uri('object'))
            : null;
        final identifier =
            followed ??
            (objectId == null
                ? null
                : (await _store.followerByActivity(
                    context,
                    objectId,
                    senderId,
                  ))?.identifier);
        if (identifier != null) {
          await _store.removeFollower(context, identifier, senderId);
        }
      case 'Accept' || 'Reject':
        await _answered(
          context,
          received,
          isAccepted: received.type == 'Accept',
        );
      case 'Block':
        if (_localAt(objectId) case final identifier?) {
          await _store.removeFollower(context, identifier, senderId);
          await _store.removeFollowing(context, identifier, senderId);
        }
      case 'Update' when objectId == senderId:
        await _store.expireRemoteActor(context, senderId);
      case 'Delete' when objectId == senderId:
        await _store.forgetRemoteActor(context, senderId);
    }
  }

  Future<void> _followed(
    C context,
    Uri activity,
    RemoteActor follower,
    Uri followed,
  ) async {
    final identifier = _localAt(followed);
    final actor = identifier == null
        ? null
        : await _actors.byIdentifier(context, identifier);
    if (actor == null) {
      return;
    }
    final before = await _store.follower(context, identifier!, follower.id);
    final decision = before?.isAccepted ?? false
        // It asks again, not having heard the answer.
        ? FollowerDecision.accept
        : await _actors.decideOnFollower(context, actor, follower);
    final follow = Follow(
      identifier: identifier,
      remote: follower.id,
      activity: activity,
      isAccepted: false,
    );
    switch (decision) {
      case FollowerDecision.accept:
        await _answer(context, follow, isAccepted: true);
      case FollowerDecision.ask:
        await _store.saveFollower(context, follow);
      case FollowerDecision.reject:
        await _store.removeFollower(context, identifier, follower.id);
        await _answer(context, follow, isAccepted: false);
    }
  }

  Future<void> _answered(
    C context,
    ReceivedActivity received, {
    required bool isAccepted,
  }) async {
    final objectId = received.objectId;
    var follow = objectId == null
        ? null
        : await _store.followingByActivity(context, objectId);
    if (follow == null) {
      // Some servers answer with a follow of their own making, naming the
      // two alone.
      final said = received.activity.objects('object').firstOrNull;
      final identifier = said?.type == 'Follow'
          ? _localAt(said!.uri('actor'))
          : null;
      follow = identifier == null
          ? null
          : await _store.following(context, identifier, received.senderId);
    }
    // Only who is followed answers.
    if (follow == null || follow.remote != received.senderId) {
      return;
    }
    if (isAccepted) {
      await _store.saveFollowing(
        context,
        Follow(
          identifier: follow.identifier,
          remote: follow.remote,
          activity: follow.activity,
          isAccepted: true,
        ),
      );
    } else {
      await _store.removeFollowing(context, follow.identifier, follow.remote);
    }
  }

  String? _localAt(Uri? uri) =>
      uri == null ? null : _addresses.identifierAt(uri);

  /// So that following, and taking it back, reach the other in order.
  static String _orderingKey(String identifier, Uri remote) =>
      'follow $identifier $remote';
}
