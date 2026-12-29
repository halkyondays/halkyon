import 'package:halkyone_federation/src/activitypub/documents.dart';
import 'package:meta/meta.dart';

/// The kinds of actors ActivityStreams has.
enum ActorType(
  /// Its name in ActivityStreams.
  final String name,
) {
  /// Someone.
  person('Person'),

  /// A community or a topic, which others follow for what is posted in it.
  group('Group'),
  organization('Organization'),

  /// Something that acts by itself; Mastodon marks it as automated.
  service('Service'),

  /// A server itself.
  application('Application'),
}

/// An actor of this server, as others are shown it.
@immutable
final class const LocalActor({
  /// What its address is made of, for good: an ID of the host's, never a
  /// name that may change (letters, digits, `-` and `_`, 64 at most).
  required final String identifier,

  /// The name others find it by, `ada` in `@ada@example.org`.
  required final String username,
  final ActorType type = ActorType.person,

  /// The name shown.
  final String? name,

  /// A few words about it, as HTML: whatever was typed must be escaped.
  final String? summaryHtml,

  /// Its page for people, where browsers asking for its address are sent.
  final Uri? url,

  /// Its picture, and its media type.
  final ({Uri url, String mediaType})? avatar,
  final DateTime? createdAt,

  /// Whether it is asked about each follower. Shown to others; what
  /// happens is [LocalActors.decideOnFollower]'s to say.
  final bool approvesFollowers = false,

  /// Whether other servers may suggest it to people.
  final bool isDiscoverable = false,

  /// Whether others are told how many follow it, and how many it follows.
  final bool tellsCounts = true,

  /// Its other addresses. One that moves here must be among them before it
  /// does: that is how others know that both are the same person's.
  final Set<Uri> alsoKnownAs = const {},

  /// Where it moved to, for good (`FederationServer.moveActor`); null where
  /// it didn't.
  final Uri? movedTo,

  /// Further properties of its document, such as `attachment`. They replace none of those made of the above.
  final Map<String, Object?> more = const {},
});

/// What becomes of someone wanting to follow.
enum FollowerDecision() {
  /// They follow from now on.
  accept,

  /// They wait until the host accepts or rejects them.
  ask,

  /// They are told no.
  reject,
}

/// The host's own side: who is here, and what they made. [C] is what the
/// host's code runs in, as a `FederationStore`'s.
abstract class LocalActors<C>() {
  /// The actor [identifier]; null where there is none, or none that others
  /// may see.
  Future<LocalActor?> byIdentifier(C context, String identifier);

  /// The identifier of the actor named [username], whatever its case; null
  /// where there is none, or none that others may see.
  Future<String?> identifierOf(C context, String username);

  /// What becomes of [follower] wanting to follow [actor]: as
  /// [LocalActor.approvesFollowers] says, and nobody follows one that moved,
  /// unless the host knows better, such
  /// as whom the person blocked.
  Future<FollowerDecision> decideOnFollower(
    C context,
    LocalActor actor,
    RemoteActor follower,
  ) async => actor.movedTo != null
      ? FollowerDecision.reject
      : actor.approvesFollowers
      ? FollowerDecision.ask
      : FollowerDecision.accept;

  /// The local actors [followers] followed [from], which moved to [to]; both
  /// said so. Returns who follows it there: all, unless the host knows
  /// better, such as who blocked [to]. None follows [from] any more.
  ///
  /// Where [to] is one of this server's own, following it is the host's to
  /// do here, as every follow between its own actors is.
  Future<Set<String>> followersMoving(
    C context,
    Set<String> followers, {
    required Uri from,
    required Uri to,
  }) async => followers;

  /// The public object at `FederationAddresses.object` of [id], as
  /// ActivityStreams JSON; a `Tombstone` for one deleted; null for one that
  /// never was, and for one not everyone may read.
  Future<Map<String, Object?>?> object(C context, String id) async => null;

  /// How many people have an account, and were here in the last month and
  /// half year; null for what isn't told.
  Future<({int? total, int? month, int? halfYear})> usage(C context) async =>
      (total: null, month: null, halfYear: null);
}
