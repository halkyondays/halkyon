import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_halkyon_server/src/federation/federation_config.dart';
import 'package:halkyone_halkyon_server/src/federation/followers.dart';
import 'package:halkyone_halkyon_server/src/feed/feed_read.dart';
import 'package:halkyone_halkyon_server/src/feed/following.dart';
import 'package:halkyone_halkyon_server/src/feed/replies.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// Whom and what the caller follows, here and on other servers, and what
/// those post (ADR 0050). It is the caller's alone: nobody here is told whom
/// they follow, but whoever is followed elsewhere sees that they do, as
/// everywhere in the fediverse.
class FeedEndpoint extends Endpoint {
  @override
  Set<Scope> get requiredScopes => {identified};

  /// Has the caller follow who or what [address] names: `@bob@example.org`,
  /// a profile's or studyset's web address, or what stands before the
  /// instance's own domain (`@ada`, `japanese-x7k2`). Somebody followed
  /// already stays so. Throws a [FeedRefusedException].
  Future<FeedSource> follow(Session session, String address) async =>
      await followFor(session, session.authenticated!.authUserId, address);

  /// Has the caller follow the studyset published as [publicId], likewise.
  Future<FeedSource> followStudyset(Session session, UuidValue publicId) async {
    // SELECT … FROM "published_studyset" WHERE "publicId" = $1
    final published = await PublishedStudyset.db.findFirstRow(
      session,
      where: (t) => t.publicId.equals(publicId),
    );
    // SELECT … FROM "published_part"
    //   WHERE "authUserId" = $1 AND "studysetId" = $2
    final root = published == null
        ? null
        : await PublishedPart.db.findFirstRow(
            session,
            where: (t) =>
                t.authUserId.equals(published.authUserId) &
                t.studysetId.equals(published.studysetId),
          );
    return await followFor(
      session,
      session.authenticated!.authUserId,
      root?.name ?? '',
    );
  }

  /// Has the caller follow [source], one of [sources], no longer.
  Future<void> unfollow(Session session, String source) async =>
      await unfollowFor(session, session.authenticated!.authUserId, source);

  /// Whom and what the caller follows, by name.
  Future<List<FeedSource>> sources(Session session) async =>
      federatesOn(session.serverpod)
      ? await sourcesOf(session, session.authenticated!.authUserId)
      : const [];

  /// The studysets inside [source], a studyset the caller follows, each
  /// before what is inside of it; none for anybody else.
  Future<List<FeedBranch>> branches(Session session, String source) async =>
      federatesOn(session.serverpod)
      ? await branchesOf(session, session.authenticated!.authUserId, source)
      : const [];

  /// Shows the caller the questions asked in [topic], one of the [branches]
  /// of [source], and in what is inside of it, or with [shown] false no
  /// longer. Throws a [NotFoundException] (`source`) for one the caller
  /// doesn't follow.
  Future<void> showBranch(
    Session session,
    String source,
    String topic, {
    required bool shown,
  }) async => await showBranchTo(
    session,
    session.authenticated!.authUserId,
    source,
    topic,
    shown: shown,
  );

  /// What those the caller follows posted, the latest first, 20 after
  /// [after], a page's `next`; with [source], what came from that one alone.
  /// Replies aren't in it.
  Future<FeedPage> posts(
    Session session, {
    String? after,
    String? source,
  }) async => federatesOn(session.serverpod)
      ? await readFeed(
          session,
          session.authenticated!.authUserId,
          after: after,
          source: source,
        )
      : FeedPage(items: const []);

  /// Has the caller answer [post], the `FeedItem.id` of another server's
  /// post, with [text], plain text of at most 600 characters. Everyone can
  /// read it. Throws a [FeedRefusedException], or a
  /// [DiscussionRefusedException] for an empty or too long [text].
  Future<FeedReply> reply(Session session, int post, String text) async =>
      await replyFor(session, session.authenticated!.authUserId, post, text);

  /// Blocks for the caller who wrote [post], the `FeedItem.id` of another
  /// server's post: the caller follows them no longer and is shown nothing of
  /// theirs, and what `FederationEndpoint.block` says. Throws a
  /// [NotFoundException] (`post`) for one the caller isn't shown.
  Future<void> block(Session session, int post) async {
    final person = session.authenticated!.authUserId;
    final shown = federatesOn(session.serverpod)
        ? await shownPost(session, person, post)
        : null;
    if (shown == null) {
      throw NotFoundException(what: 'post');
    }
    final remote = shown.post.remote!;
    await blockRemote(session, person, Uri.parse(remote), shown.post.name!);
    await unfollowFor(session, person, remote);
  }

  /// What the caller answered to other servers' posts, the latest first, 50
  /// after the one named [after]; kept until they delete it.
  Future<List<FeedReply>> replies(Session session, {UuidValue? after}) async =>
      await allRepliesOf(
        session,
        session.authenticated!.authUserId,
        after: after,
      );

  /// Takes back [reply], one of the caller's: here, and on the servers it
  /// was sent to as far as they heed it. Throws a [NotFoundException]
  /// (`reply`) for any other.
  Future<void> deleteReply(Session session, UuidValue reply) async =>
      await deleteReplyFor(session, session.authenticated!.authUserId, reply);
}
