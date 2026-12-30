import 'dart:typed_data';

import 'package:halkyone_federation/src/activitypub/documents.dart';
import 'package:meta/meta.dart';

/// The keys a local actor signs with, secret: RSA for requests, Ed25519 for
/// the activities themselves.
typedef ActorKeys = ({String rsaPem, Uint8List ed25519Seed});

/// A local actor's place in the federation, which outlives the person or
/// thing it stood for; its keys go once it is deleted and nothing is left to sign.
typedef ActorIdentity = ({ActorKeys? keys, bool isDeleted});

/// An actor of another server as this one last read it.
typedef CachedActor = ({RemoteActor actor, DateTime fetchedAt});

/// Who follows whom: a local actor by its [identifier], a remote one by
/// address.
@immutable
final class const Follow({
  required final String identifier,
  required final Uri remote,

  /// The address of the `Follow` activity.
  required final Uri activity,

  /// Whether who is followed agreed.
  required final bool isAccepted,
});

/// An actor of another server with the local ones it follows, by their
/// identifiers.
typedef FollowerOfSome = ({RemoteActor actor, Set<String> follows});

/// An activity a local actor sent.
@immutable
final class const OutgoingActivity({
  /// The last part of its address.
  required final String id,

  /// Which local actor sent it.
  required final String sender,

  /// The activity as it goes out, its proof within.
  required final Map<String, Object?> json,

  /// Whether anyone may read it, at its address and in the outbox.
  required final bool isPublic,

  /// The address of what it is about; null for none.
  final Uri? object,
});

/// Where a delivery goes.
@immutable
sealed class const DeliveryTarget();

/// To [inbox].
final class const ToInbox(final Uri inbox) extends DeliveryTarget;

/// To the own inbox of [actor], looked up when it is delivered.
final class const ToActor(final Uri actor) extends DeliveryTarget;

/// An activity on its way to one inbox.
@immutable
final class const Delivery({
  /// What the store knows it by.
  required final Object id,
  required final String sender,
  required final Map<String, Object?> json,
  required final DeliveryTarget target,

  /// How often it was tried before.
  required final int attempts,
});

/// What a `FederationServer` keeps. A host implements it on its database;
/// `MemoryFederationStore` (`testing.dart`) is for tests. [C] is what the
/// host's own code runs in, such as a session with its transaction.
abstract interface class FederationStore<C>() {
  /// Runs [action] so that everything it writes through the context it is
  /// given holds together, or, where it throws, not at all.
  Future<R> atomically<R>(C context, Future<R> Function(C context) action);

  // Local actors.

  /// The identity of [identifier]; null for one that has none yet.
  Future<ActorIdentity?> identity(C context, String identifier);

  /// Gives [identifier] [keys], unless it has some already, and returns
  /// those it has: two requests may both find it without.
  Future<ActorIdentity> addIdentity(
    C context,
    String identifier,
    ActorKeys keys,
  );

  /// Gives [identifier] [keys] in place of those it has, which need not be
  /// readable any more. Whether it did: not where it has none, and not where
  /// it is deleted.
  Future<bool> replaceKeys(C context, String identifier, ActorKeys keys);

  /// Every identifier that has an identity and isn't deleted.
  Future<Set<String>> identifiers(C context);

  /// Marks [identifier] deleted, for good, and forgets its follows and what
  /// it sent, all but [last], the activity telling others.
  Future<void> deleteIdentity(
    C context,
    String identifier, {
    required String last,
  });

  // Actors of other servers.

  Future<CachedActor?> remoteActor(C context, Uri id);

  Future<void> saveRemoteActor(
    C context,
    RemoteActor actor, {
    required DateTime fetchedAt,
  });

  /// Has [id] read anew before it is next relied on, where it is known.
  Future<void> expireRemoteActor(C context, Uri id);

  /// Forgets [id], and with it every follow of and by it.
  Future<void> forgetRemoteActor(C context, Uri id);

  // Who follows local actors.

  /// Who follows any of [identifiers], accepted, each once with all of them
  /// it follows, by address, at most [limit] after [after].
  Future<List<FollowerOfSome>> followersOfSome(
    C context,
    Set<String> identifiers, {
    required int limit,
    Uri? after,
  });

  /// The follow of [identifier] by [remote]; null for none.
  Future<Follow?> follower(C context, String identifier, Uri remote);

  /// The follow of a local actor by [remote] that [activity] asked for; null
  /// for none.
  Future<Follow?> followerByActivity(C context, Uri activity, Uri remote);

  /// Adds [follow], or replaces the one of the same two. The remote actor
  /// is known already.
  Future<void> saveFollower(C context, Follow follow);

  Future<void> removeFollower(C context, String identifier, Uri remote);

  /// The followers of [identifier] that [isAccepted] says, by address, at
  /// most [limit] after [after].
  Future<List<Follow>> followers(
    C context,
    String identifier, {
    required bool isAccepted,
    required int limit,
    Uri? after,
  });

  /// How many follow [identifier], those waiting left out.
  Future<int> followerCount(C context, String identifier);

  /// Each inbox an activity for all followers of [identifier] goes to: a
  /// server's shared one once, where it has one.
  Future<Set<Uri>> followerInboxes(C context, String identifier);

  // Whom local actors follow.

  Future<Follow?> following(C context, String identifier, Uri remote);

  /// The follow by a local actor that [activity] asked for; null for none.
  Future<Follow?> followingByActivity(C context, Uri activity);

  Future<void> saveFollowing(C context, Follow follow);

  Future<void> removeFollowing(C context, String identifier, Uri remote);

  /// The local actors following [remote], whose agreement they have.
  Future<Set<String>> localFollowersOf(C context, Uri remote);

  /// How many [identifier] follows, those that didn't agree left out.
  Future<int> followingCount(C context, String identifier);

  /// Every actor [identifier] follows or asked to.
  Future<Set<Uri>> followedBy(C context, String identifier);

  // Activities.

  /// Notes that [activity] came to [inbox] (an identifier, or empty for the
  /// shared one) at [now]; false where it had come there before, or, with
  /// [isPassedOn], anywhere: others may send it to every inbox here.
  Future<bool> addReceived(
    C context,
    Uri activity, {
    required String inbox,
    required DateTime now,
    bool isPassedOn = false,
  });

  /// Keeps [activity] and queues a delivery to each of [targets], from
  /// [now] on. Deliveries with the same [orderingKey] reach an inbox in the
  /// order they were queued.
  Future<void> addOutgoing(
    C context,
    OutgoingActivity activity, {
    required Iterable<DeliveryTarget> targets,
    required DateTime now,
    String? orderingKey,
  });

  /// The activity [id], of a sender not deleted, if it is public; null
  /// otherwise.
  Future<OutgoingActivity?> publicActivity(C context, String id);

  /// The public activities of [sender], the newest first, at most [limit]
  /// before the one named [before].
  Future<List<OutgoingActivity>> outbox(
    C context,
    String sender, {
    required int limit,
    String? before,
  });

  Future<int> outboxCount(C context, String sender);

  /// Forgets every activity of [sender] about [object], and the one named
  /// [id], with what of them is still to be delivered.
  Future<void> forgetActivities(
    C context,
    String sender, {
    Uri? object,
    String? id,
  });

  // Deliveries.

  /// Takes at most [limit] deliveries due at [now], so that nobody else
  /// takes them until [lease] has passed. None whose ordering key another,
  /// earlier one still waits under for the same target.
  Future<List<Delivery>> claimDeliveries(
    C context, {
    required DateTime now,
    required Duration lease,
    required int limit,
  });

  /// Forgets [delivery], made or given up.
  Future<void> finishDelivery(C context, Delivery delivery);

  /// Has [delivery] tried again at [at].
  Future<void> retryDelivery(C context, Delivery delivery, DateTime at);

  // Blocked servers.

  /// The names of [domains] that are blocked.
  Future<Set<String>> blockedAmong(C context, Set<String> domains);

  /// Every blocked name, in order.
  Future<List<String>> blockedDomains(C context);

  /// Blocks [domain], and forgets the actors of it and of the names below
  /// it, with their follows and what is on its way to them.
  Future<void> blockDomain(C context, String domain);

  Future<void> unblockDomain(C context, String domain);

  /// Forgets what is of no more use: activities received before
  /// [receivedBefore], those sent to some alone once delivered, the keys of
  /// deleted actors once nothing is left to sign, and remote actors nobody
  /// follows or is followed by that were read before [actorsBefore].
  Future<void> prune(
    C context, {
    required DateTime receivedBefore,
    required DateTime actorsBefore,
  });
}
