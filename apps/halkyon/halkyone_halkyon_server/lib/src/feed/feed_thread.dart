import 'dart:async';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:halkyone_federation_server/federation.dart';
import 'package:halkyone_halkyon_server/src/discussion/discussion_rules.dart';
import 'package:halkyone_halkyon_server/src/federation/followers.dart';
import 'package:halkyone_halkyon_server/src/federation/foreign_posts.dart';
import 'package:halkyone_halkyon_server/src/federation/public_studysets.dart';
import 'package:halkyone_halkyon_server/src/federation/public_threads.dart';
import 'package:halkyone_halkyon_server/src/federation/rich_html.dart';
import 'package:halkyone_halkyon_server/src/feed/feed_intake.dart';
import 'package:halkyone_halkyon_server/src/feed/feed_read.dart';
import 'package:halkyone_halkyon_server/src/feed/replies.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart' hide Note;
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

// What was replied to a post of another server (ADR 0050). Few send it here
// unasked: communities, which pass on everything, and who answers somebody of
// here. So the post's server is asked once somebody opens the post, and each
// reply is read from the server of who wrote it, which alone can say what they
// did.

/// How long what a server says of the replies to a post counts.
const repliesLifetime = Duration(minutes: 10);

/// How long a reply that was read counts.
const commentLifetime = Duration(hours: 1);

/// How many replies are read at once, and how many pages naming them.
const _maxRead = 30;
const _maxPages = 3;

/// How long who opens a post waits for other servers at most; what comes
/// later shows the next time.
const _patience = Duration(seconds: 8);

/// How often somebody has other servers asked in an hour.
final _askingPerPerson = DatabaseRateLimiter(
  RateLimiterConfig(
    domain: 'feed_thread',
    source: 'per_person',
    maxAttempts: 120,
    timeframe: const Duration(hours: 1),
  ),
);

/// The post [id] of another server and what was replied to it, as [viewer] is
/// shown it; null for a post they aren't.
Future<FeedThread?> threadFor(
  Session session,
  UuidValue viewer,
  int id,
) async {
  final post = (await shownPost(session, viewer, id))?.post;
  if (post == null) {
    return null;
  }
  await _askForReplies(session, viewer, post);
  final item = (await readFeed(
    session,
    viewer,
    only: id,
  )).items.singleOrNull;
  return item == null
      ? null
      : FeedThread(
          // Its answers are among all the others.
          post: item..replies = const [],
          comments: await _commentsOn(session, viewer, post),
        );
}

/// The reply [id] to [post], where [viewer] is shown it; null for any other.
Future<FeedComment?> shownComment(
  Session session,
  UuidValue viewer,
  FeedPost post,
  int id,
) async => (await _shownComments(
  session,
  viewer,
  post,
)).where((comment) => comment.id == id).firstOrNull;

/// What was read of the replies to [post], but for those of whom [viewer] or
/// an operator blocked, the oldest first.
Future<List<FeedComment>> _shownComments(
  Session session,
  UuidValue viewer,
  FeedPost post,
) async {
  // SELECT … FROM "feed_comment"
  //   WHERE "postId" = $1 AND "remote" IS NOT NULL ORDER BY "writtenAt", "id"
  final comments = await FeedComment.db.find(
    session,
    where: (t) => t.postId.equals(post.id) & t.remote.notEquals(null),
    orderByList: (t) => [t.writtenAt.asc(), t.id.asc()],
  );
  final blocked = {
    // SELECT … FROM "federation_block" WHERE "authUserId" = $1
    for (final block in await FederationBlock.db.find(
      session,
      where: (t) => t.authUserId.equals(viewer),
    ))
      block.remote,
  };
  final blockedServers = await HalkyoneFederation.of(
    session.serverpod,
  ).blockedDomains(session.federation());
  return [
    for (final comment in comments)
      if (!blocked.contains(comment.remote) &&
          !isWithin(comment.host!, blockedServers))
        comment,
  ];
}

Future<List<FeedThreadComment>> _commentsOn(
  Session session,
  UuidValue viewer,
  FeedPost post,
) async {
  final elsewhere = await _shownComments(session, viewer, post);
  final names = {for (final comment in elsewhere) comment.uri: comment.name};
  // SELECT … FROM "fediverse_reply" WHERE "object" = ANY($1)
  //   ORDER BY "createdAt" LIMIT 200
  final here = await FediverseReply.db.find(
    session,
    where: (t) => t.object.inSet({post.uri, ...names.keys}),
    orderBy: (t) => t.createdAt,
    limit: maxComments,
  );
  final people = <UuidValue, FeedbackPerson>{};
  for (final writer in {for (final reply in here) reply.authUserId}) {
    // One's own show also while one isn't visible, to take them back.
    if (writer == viewer ||
        (await federates(session, writer) &&
            !await isBlockedHere(session, writer, by: viewer))) {
      if (await personHere(session, writer) case final person?) {
        people[writer] = person;
      }
    }
  }
  final addresses = HalkyoneFederation.of(session.serverpod).addresses;
  for (final reply in here) {
    if (people[reply.authUserId] case final writer?) {
      names['${addresses.object(replyObjectId(reply.id!))}'] =
          '@${writer.handle}';
    }
  }
  return [
    for (final comment in elsewhere)
      FeedThreadComment(
        id: comment.id,
        by: personElsewhere(comment.name!, comment.displayName),
        to: names[comment.inReplyTo],
        body: comment.body,
        url: comment.url,
        writtenAt: comment.writtenAt,
      ),
    for (final reply in here)
      if (people[reply.authUserId] case final writer?)
        FeedThreadComment(
          by: writer,
          to: names[reply.object],
          body: ForeignText.read(
            plainToHtml(reply.body),
          ).rich(maxBytes: maxBodyBytes),
          writtenAt: reply.createdAt,
          mine: reply.authUserId == viewer ? replyView(reply) : null,
        ),
  ]..sort((a, b) => a.writtenAt.compareTo(b.writtenAt));
}

/// Asks other servers for the replies to [post], unless they were a moment
/// ago, or for [viewer] too often already.
Future<void> _askForReplies(
  Session session,
  UuidValue viewer,
  FeedPost post,
) async {
  final now = clock.now().toUtc();
  // SELECT count(*) FROM "feed_comment"
  //   WHERE "postId" = $1 AND ("askedAt" IS NULL OR "askedAt" < $2)
  final isDue =
      post.repliesAt == null ||
      post.repliesAt!.isBefore(now.subtract(repliesLifetime)) ||
      await FeedComment.db.count(
            session,
            where: (t) =>
                t.postId.equals(post.id) &
                (t.askedAt.equals(null) |
                    (t.askedAt < now.subtract(commentLifetime))),
          ) >
          0;
  if (!isDue ||
      !await _askingPerPerson.tryRecordAttempt(session, key: viewer.uuid)) {
    return;
  }
  await _ask(session.serverpod, post).timeout(_patience, onTimeout: () {});
}

/// Asks in sessions of its own, which outlast the caller's where a server is
/// slow; a failure is reported here, and what there is shows.
Future<void> _ask(Serverpod pod, FeedPost post) async {
  try {
    await _askServers(pod, post);
  } on Object catch (error) {
    stderr.writeln('Reading the replies to ${post.uri} failed: $error');
  }
}

Future<void> _askServers(Serverpod pod, FeedPost post) async {
  await pod.withSession((session) => _nameReplies(session, post));
  final due = await pod.withSession((session) async {
    final now = clock.now().toUtc();
    // Nobody else reads them meanwhile.
    final rows = await session.db.unsafeQuery(
      'UPDATE "feed_comment" SET "askedAt" = @now '
      'WHERE "id" IN (SELECT "id" FROM "feed_comment" '
      'WHERE "postId" = @post AND ("askedAt" IS NULL OR "askedAt" < @old) '
      'ORDER BY "askedAt" NULLS FIRST, "id" LIMIT $_maxRead '
      'FOR UPDATE SKIP LOCKED) RETURNING "id"',
      parameters: QueryParameters.named({
        'post': post.id,
        'now': now,
        'old': now.subtract(commentLifetime),
      }),
    );
    return [for (final row in rows) row.single! as int];
  });
  await Future.wait([
    for (final id in due)
      pod.withSession((session) => _readComment(session, post, id)),
  ]);
}

/// Keeps the addresses of the replies to [post] that its server names.
Future<void> _nameReplies(Session session, FeedPost post) async {
  final now = clock.now().toUtc();
  // UPDATE "feed_post" SET "repliesAt" = $1 WHERE "id" = $2
  //   AND ("repliesAt" IS NULL OR "repliesAt" < $3)
  final taken = await FeedPost.db.updateWhere(
    session,
    columnValues: (t) => [t.repliesAt(now)],
    where: (t) =>
        t.id.equals(post.id) &
        (t.repliesAt.equals(null) |
            (t.repliesAt < now.subtract(repliesLifetime))),
  );
  if (taken.isEmpty) {
    return;
  }
  final server = HalkyoneFederation.of(session.serverpod);
  final context = session.federation();
  final uri = Uri.parse(post.uri);
  final named = <Uri>{};
  try {
    // The post holds its replies, or says where they are; so do they their
    // first page, and each page the next.
    ApObject? holder = await server.fetch(context, uri);
    var where = 'replies';
    for (var page = 0; page <= _maxPages && holder != null; page++) {
      final within = holder.objects(where).firstOrNull;
      final at = within == null ? holder.uri(where) : null;
      final next =
          within ??
          (at == null || !isSameOrigin(at, uri)
              ? null
              : await server.fetch(context, at));
      if (next != null) {
        named
          ..addAll(next.uris('items'))
          ..addAll(next.uris('orderedItems'));
      }
      holder = next;
      where = next != null && next.json.containsKey('first') ? 'first' : 'next';
    }
  } on FetchException {
    // What was named so far counts.
  }
  await nameComments(session, post.id!, {
    for (final reply in named)
      if (!isSameOrigin(reply, server.addresses.origin)) reply,
  });
}

Future<void> _readComment(Session session, FeedPost post, int id) async {
  // SELECT … FROM "feed_comment" WHERE "id" = $1
  final comment = await FeedComment.db.findById(session, id);
  if (comment == null) {
    return;
  }
  final server = HalkyoneFederation.of(session.serverpod);
  final context = session.federation();
  FeedComment? read;
  try {
    final object = await server.fetch(context, Uri.parse(comment.uri));
    final author = object.uris('attributedTo').firstOrNull;
    final to = object.uri('inReplyTo');
    // Who another server's reply is by, only that server may say; and what
    // it replies to, only the reply itself.
    if (author != null &&
        to != null &&
        isSameOrigin(author, object.id!) &&
        isPostForEveryone(object) &&
        await postAbove(session, to) == post.id) {
      final writer = await server.remoteActor(context, author);
      final written = object.time('published');
      final now = clock.now().toUtc();
      final text = foreignTextOf(object);
      if (!text.isEmpty) {
        read = comment.copyWith(
          uri: '${object.id}',
          inReplyTo: '$to',
          remote: '${writer.id}',
          host: writer.id.host.toLowerCase(),
          name: nameOf(writer),
          displayName: displayNameOf(writer),
          body: text.rich(maxBytes: maxBodyBytes),
          url:
              '${object.uris('url').where((url) => isSameOrigin(url, object.id!)).firstOrNull ?? object.id}',
          writtenAt: written == null || written.isAfter(now) ? now : written,
        );
      }
    }
  } on FetchException catch (error) {
    if (error.failure == FetchFailure.unavailable) {
      // Asked for again when it is due.
      return;
    }
  }
  final isTwice =
      read != null &&
      read.uri != comment.uri &&
      // SELECT count(*) FROM "feed_comment" WHERE "uri" = $1
      await FeedComment.db.count(
            session,
            where: (t) => t.uri.equals(read!.uri),
          ) >
          0;
  if (read == null || isTwice) {
    // DELETE FROM "feed_comment" WHERE "id" = $1
    await FeedComment.db.deleteWhere(session, where: (t) => t.id.equals(id));
  } else {
    // UPDATE "feed_comment" SET … WHERE "id" = $1
    await FeedComment.db.updateWhere(
      session,
      columnValues: (t) => [
        t.uri(read!.uri),
        t.inReplyTo(read.inReplyTo),
        t.remote(read.remote),
        t.host(read.host),
        t.name(read.name),
        t.displayName(read.displayName),
        t.body(read.body),
        t.url(read.url),
        t.writtenAt(read.writtenAt),
      ],
      where: (t) => t.id.equals(id),
    );
  }
}
