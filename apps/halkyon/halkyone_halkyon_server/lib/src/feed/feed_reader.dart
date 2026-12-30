import 'dart:async';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:halkyone_federation_server/federation.dart';
import 'package:halkyone_halkyon_server/src/distribution/elsewhere.dart';
import 'package:halkyone_halkyon_server/src/feed/feed_intake.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:halkyone_halkyon_server/src/news/news.dart';
import 'package:serverpod/serverpod.dart';

/// How long what reached followers is kept.
const feedLifetime = Duration(days: 90);

/// Reads from their own servers the posts that others passed on, and forgets
/// what is too old. Each process of the instance may run one: no post is read
/// by two at once.
final class FeedReader {
  /// Starts reading for [_pod], which has started, after each `interval`.
  FeedReader.start(
    this._pod, {
    Duration interval = const Duration(seconds: 5),
  }) {
    _reading = Timer.periodic(interval, (_) => _read());
    _forgetting = Timer.periodic(const Duration(hours: 1), (_) => _forget());
    _forget();
  }

  final Serverpod _pod;
  late final Timer _reading;
  late final Timer _forgetting;
  Future<void>? _busy;

  void _read() => _busy ??= _unfailing(() async {
    while (await readDuePosts(_pod) == _batch) {}
  }).whenComplete(() => _busy = null);

  void _forget() => unawaited(
    _unfailing(() => _pod.withSession(forgetOldPosts)),
  );

  Future<void> _unfailing(Future<void> Function() action) async {
    try {
      await action();
    } on Object catch (error) {
      stderr.writeln('Reading what people follow failed: $error');
    }
  }

  /// Stops, once what is being read is.
  Future<void> stop() async {
    _reading.cancel();
    _forgetting.cancel();
    await _busy;
  }
}

const _batch = 10;

/// How often a post is asked for before it is given up.
const _maxAttempts = 6;

/// Reads the posts that are due, a few at once, and returns how many it
/// tried.
Future<int> readDuePosts(Serverpod pod) async {
  final due = await pod.withSession((session) async {
    final now = clock.now().toUtc();
    // What the last attempt broke on would break again.
    // DELETE FROM "feed_post" WHERE "dueAt" <= $1 AND "attempts" >= $2
    await FeedPost.db.deleteWhere(
      session,
      where: (t) => (t.dueAt <= now) & (t.attempts >= _maxAttempts),
    );
    // Taken for five minutes, in which nobody else tries it.
    final rows = await session.db.unsafeQuery(
      'UPDATE "feed_post" SET "dueAt" = @later, "attempts" = "attempts" + 1 '
      'WHERE "id" IN (SELECT "id" FROM "feed_post" WHERE "dueAt" <= @now '
      'ORDER BY "dueAt" LIMIT $_batch FOR UPDATE SKIP LOCKED) '
      'RETURNING "id"',
      parameters: QueryParameters.named({
        'now': now,
        'later': now.add(const Duration(minutes: 5)),
      }),
    );
    return [for (final row in rows) row.single! as int];
  });
  await Future.wait([
    for (final id in due) pod.withSession((session) => _readPost(session, id)),
  ]);
  return due.length;
}

Future<void> _readPost(Session session, int id) async {
  // SELECT … FROM "feed_post" WHERE "id" = $1
  final post = await FeedPost.db.findById(session, id);
  if (post == null) {
    return;
  }
  final server = HalkyoneFederation.of(session.serverpod);
  final context = session.federation();
  FeedPost? read;
  try {
    final object = await server.fetch(context, Uri.parse(post.uri));
    final author = object.uris('attributedTo').firstOrNull;
    // Who another server's post is by, only that server may say.
    if (author != null &&
        isSameOrigin(author, object.id!) &&
        isForFeed(object)) {
      read = readPost(object, await server.remoteActor(context, author));
    }
  } on FetchException catch (error) {
    if (error.failure == FetchFailure.unavailable &&
        post.attempts < _maxAttempts) {
      // UPDATE "feed_post" SET "dueAt" = $1 WHERE "id" = $2
      await FeedPost.db.updateRow(
        session,
        post.copyWith(
          dueAt: clock.now().toUtc().add(
            Duration(minutes: 1 << (2 * (post.attempts - 1))),
          ),
        ),
        columns: (t) => [t.dueAt],
      );
      return;
    }
  }
  await session.db.transaction((transaction) async {
    if (read == null) {
      // DELETE FROM "feed_post" WHERE "id" = $1
      await FeedPost.db.deleteWhere(
        session,
        where: (t) => t.id.equals(id),
        transaction: transaction,
      );
      return;
    }
    // The same post by another of its addresses may be here already.
    // SELECT … FROM "feed_post" WHERE "uri" = $1 AND "id" <> $2
    final other = await FeedPost.db.findFirstRow(
      session,
      where: (t) => t.uri.equals(read!.uri) & t.id.notEquals(id),
      transaction: transaction,
    );
    if (other == null) {
      // UPDATE "feed_post" SET … WHERE "id" = $1
      await FeedPost.db.updateWhere(
        session,
        columnValues: (t) => [
          t.uri(read!.uri),
          t.remote(read.remote),
          t.host(read.host),
          t.name(read.name),
          t.displayName(read.displayName),
          t.title(read.title),
          t.body(read.body),
          t.url(read.url),
          t.link(read.link),
          t.topics(read.topics),
          t.writtenAt(read.writtenAt),
          t.dueAt(null),
          t.attempts(0),
        ],
        where: (t) => t.id.equals(id),
        transaction: transaction,
      );
      await expectRelease(
        session,
        read!.link,
        host: read.host,
        transaction: transaction,
      );
      // Not of an edit.
      if (post.remote == null) {
        await noteFeedNews(session, id, transaction: transaction);
      }
      return;
    }
    // SELECT … FROM "feed_entry" WHERE "postId" = $1
    for (final entry in await FeedEntry.db.find(
      session,
      where: (t) => t.postId.equals(id),
      transaction: transaction,
    )) {
      await addToFeed(
        session,
        other,
        {entry.source},
        activity: entry.activity,
        transaction: transaction,
      );
    }
    await FeedPost.db.deleteWhere(
      session,
      where: (t) => t.id.equals(id),
      transaction: transaction,
    );
  });
}

/// Forgets what reached followers longer ago than [feedLifetime], and the
/// posts nobody passes on any more.
Future<void> forgetOldPosts(Session session) async {
  // DELETE FROM "feed_entry" WHERE "at" < $1
  await FeedEntry.db.deleteWhere(
    session,
    where: (t) => t.at < clock.now().toUtc().subtract(feedLifetime),
  );
  await session.db.unsafeExecute(
    'DELETE FROM "feed_post" p WHERE NOT EXISTS '
    '(SELECT 1 FROM "feed_entry" e WHERE e."postId" = p."id")',
  );
}
