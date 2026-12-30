import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_halkyon_server/src/federation/federation_config.dart';
import 'package:halkyone_halkyon_server/src/federation/followers.dart';
import 'package:halkyone_halkyon_server/src/feed/feed_read.dart';
import 'package:halkyone_halkyon_server/src/feed/feed_thread.dart';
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

  /// Has the caller notified, on the devices where they want to be, of what
  /// comes from [source], which they follow, from now on, or with [on] false
  /// no longer. Throws a [NotFoundException] (`source`) for one the caller
  /// doesn't follow.
  Future<void> notify(
    Session session,
    String source, {
    required bool on,
  }) async => await notifyOf(
    session,
    session.authenticated!.authUserId,
    source,
    on: on,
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
  /// read it. With [comment], the `FeedThreadComment.id` of a reply to it,
  /// that is answered instead. Throws a [FeedRefusedException], or a
  /// [DiscussionRefusedException] for an empty or too long [text].
  Future<FeedReply> reply(
    Session session,
    int post,
    String text, {
    int? comment,
  }) async => await replyFor(
    session,
    session.authenticated!.authUserId,
    post,
    text,
    comment: comment,
  );

  /// The [post], the `FeedItem.id` of another server's post, and what was
  /// replied to it there and here, asking the other servers for it unless
  /// they were a moment ago. Throws a [NotFoundException] (`post`) for one
  /// the caller isn't shown.
  Future<FeedThread> thread(Session session, int post) async =>
      (federatesOn(session.serverpod)
          ? await threadFor(session, session.authenticated!.authUserId, post)
          : null) ??
      (throw NotFoundException(what: 'post'));

  /// Which web pages the posts of other servers the caller is shown are
  /// about, the latest first. The app finds the page they read among them
  /// itself, so that the instance isn't told what they read.
  Future<List<FeedLink>> links(Session session) async =>
      federatesOn(session.serverpod)
      ? await feedLinks(session, session.authenticated!.authUserId)
      : const [];

  /// Blocks for the caller who wrote [comment], the `FeedThreadComment.id` of
  /// a reply to [post], as [block] does who wrote that. Throws a
  /// [NotFoundException] (`comment`) for one the caller isn't shown.
  Future<void> blockCommenter(Session session, int post, int comment) async {
    final person = session.authenticated!.authUserId;
    final shown = federatesOn(session.serverpod)
        ? await shownPost(session, person, post)
        : null;
    final written = shown == null
        ? null
        : await shownComment(session, person, shown.post, comment);
    if (written == null) {
      throw NotFoundException(what: 'comment');
    }
    final remote = written.remote!;
    await blockRemote(session, person, Uri.parse(remote), written.name!);
    await unfollowFor(session, person, remote);
  }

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
