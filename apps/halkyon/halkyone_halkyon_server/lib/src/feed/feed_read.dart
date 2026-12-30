import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_federation_server/federation.dart';
import 'package:halkyone_halkyon_distribution/halkyone_halkyon_distribution.dart';
import 'package:halkyone_halkyon_server/src/discussion/discussion_rules.dart';
import 'package:halkyone_halkyon_server/src/distribution/studyset_sources.dart';
import 'package:halkyone_halkyon_server/src/federation/public_threads.dart';
import 'package:halkyone_halkyon_server/src/federation/release_notes.dart';
import 'package:halkyone_halkyon_server/src/federation/rich_html.dart';
import 'package:halkyone_halkyon_server/src/feed/replies.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart' hide Note;
import 'package:serverpod/serverpod.dart';

/// How many posts are given at once.
const feedPageSize = 20;

/// How many posts are news at most.
const maxNewsPosts = 100;

/// What [viewer] is shown by those they follow, the latest first, after what
/// [after], a `FeedPage.next`, names; with [source], by that one alone. What
/// is of here shows only as long as everyone may see it. With [only], a
/// `FeedItem.id`, that alone, if they are shown it. With [isNews], what they
/// want to be notified of alone: what came since they switched the bell on for
/// where it is from, within the last [newsLifetime], but for what they wrote.
Future<FeedPage> readFeed(
  Session session,
  UuidValue viewer, {
  String? after,
  String? source,
  int? only,
  bool isNews = false,
}) async {
  final (at, id) = _cursor(after);
  final size = isNews ? maxNewsPosts : feedPageSize;
  // Each post once, when it first came to them, whoever passed it on; not
  // through a studyset where it was asked in one switched off for it.
  final rows = await session.db.unsafeQuery(
    '''
SELECT p."id", min(e."at") AS "at",
  jsonb_object_agg(f."source", coalesce(f."displayName", f."name"))::text
    AS "through"
$_shown
  AND (@source::text IS NULL OR f."source" = @source)
  AND (@only::bigint IS NULL OR p."id" = @only)
${isNews ? _isNews : ''}
  AND (p."remote" IS NOT NULL OR p."questionId" IS NOT NULL
    OR p."version" IS NOT NULL)
GROUP BY p."id"
HAVING @at::timestamp IS NULL OR (min(e."at"), p."id") < (@at, @id)
ORDER BY min(e."at") DESC, p."id" DESC
LIMIT ${size + 1}
''',
    parameters: QueryParameters.named({
      'viewer': viewer.uuid,
      'source': source,
      'only': only,
      if (isNews) 'since': clock.now().toUtc().subtract(newsLifetime),
      'at': at,
      'id': id,
    }),
  );
  final page = rows.take(size).toList();
  final ids = {for (final row in page) row[0]! as int};
  // SELECT … FROM "feed_post" WHERE "id" = ANY($1)
  final posts = {
    for (final post
        in ids.isEmpty
            ? const <FeedPost>[]
            : await FeedPost.db.find(session, where: (t) => t.id.inSet(ids)))
      post.id!: post,
  };
  final blockedServers = await HalkyoneFederation.of(
    session.serverpod,
  ).blockedDomains(session.federation());
  final replies = await repliesOf(session, viewer, {
    for (final post in posts.values)
      if (post.remote != null) post.uri,
  });
  final fetchesElsewhere = StudysetSources.of(
    session.serverpod,
  ).hosts.isNotEmpty;
  final items = <FeedItem>[];
  for (final row in page) {
    final post = posts[row[0]];
    final through = (jsonDecode(row[2]! as String) as Map<String, Object?>)
        .cast<String, String>();
    final item = switch (post) {
      null => null,
      FeedPost(questionId: final question?) => await _question(
        session,
        viewer,
        post,
        question,
        through,
      ),
      FeedPost(version: _?) => await _release(session, viewer, post, through),
      FeedPost(:final host?) when !isWithin(host, blockedServers) => FeedItem(
        id: post.id!,
        kind: 'post',
        by: personElsewhere(post.name!, post.displayName),
        through: _but(post.remote, through),
        title: post.title,
        body: post.body,
        url: post.url,
        link: post.link,
        studysetAddress: fetchesElsewhere
            ? StudysetAddress.linked(post.link)?.toString()
            : null,
        writtenAt: post.writtenAt,
        replies: replies[post.uri] ?? const [],
      ),
      _ => null,
    };
    if (item != null) {
      items.add(item);
    }
  }
  return FeedPage(
    items: items,
    next: rows.length <= size
        ? null
        : '${(page.last[1]! as DateTime).microsecondsSinceEpoch}'
              '-${page.last[0]}',
  );
}

/// How long something is news.
const newsLifetime = Duration(days: 2);

const _isNews = '''
  AND f."notifySince" <= e."at"
  AND e."at" > @since
  AND NOT EXISTS (
    SELECT 1 FROM "discussion_post" q
    WHERE q."id" = p."questionId" AND q."authUserId" = @viewer
  )''';

/// How many of the latest posts are looked through for one page.
const maxFeedLinks = 1000;

/// Which web pages the posts [viewer] is shown are about, the latest
/// [maxFeedLinks] of other servers.
Future<List<FeedLink>> feedLinks(Session session, UuidValue viewer) async {
  final blockedServers = await HalkyoneFederation.of(
    session.serverpod,
  ).blockedDomains(session.federation());
  return [
    for (final row in await session.db.unsafeQuery(
      '''
SELECT p."id", p."link", p."url", p."host", p."name", p."displayName"
$_shown AND p."remote" IS NOT NULL
GROUP BY p."id"
ORDER BY min(e."at") DESC, p."id" DESC
LIMIT $maxFeedLinks
''',
      parameters: QueryParameters.named({'viewer': viewer.uuid}),
    ))
      if (!isWithin(row[3]! as String, blockedServers))
        FeedLink(
          id: row[0]! as int,
          by: personElsewhere(row[4]! as String, row[5] as String?),
          link: row[1] as String?,
          url: row[2] as String?,
        ),
  ];
}

/// The post [id] of another server, where [viewer] is shown it by somebody
/// they follow, and the community it came to them through; null for any
/// other.
Future<({FeedPost post, String? group})?> shownPost(
  Session session,
  UuidValue viewer,
  int id,
) async {
  final through = await session.db.unsafeQuery(
    '''
SELECT f."source", f."kind"
$_shown AND p."id" = @id AND p."remote" IS NOT NULL
ORDER BY e."id"
''',
    parameters: QueryParameters.named({'viewer': viewer.uuid, 'id': id}),
  );
  // SELECT … FROM "feed_post" WHERE "id" = $1
  final post = through.isEmpty ? null : await FeedPost.db.findById(session, id);
  if (post == null ||
      isWithin(
        post.host!,
        await HalkyoneFederation.of(
          session.serverpod,
        ).blockedDomains(session.federation()),
      )) {
    return null;
  }
  return (
    post: post,
    group: through
        .where((row) => row[1] != 'person')
        .map((row) => row[0]! as String)
        .firstOrNull,
  );
}

/// Every post (`p`) that came (`e`) from one whom `@viewer` follows (`f`), but
/// for what they switched off and whom they blocked.
const _shown = '''
FROM "feed_follow" f
JOIN "feed_entry" e ON e."source" = f."source"
JOIN "feed_post" p ON p."id" = e."postId"
WHERE f."authUserId" = @viewer
  AND NOT EXISTS (
    SELECT 1 FROM "feed_mute" m
    WHERE m."followId" = f."id"
      AND strpos(p."topics", '|' || m."topic" || '|') > 0
  )
  AND NOT EXISTS (
    SELECT 1 FROM "federation_block" b
    WHERE b."authUserId" = @viewer AND b."remote" = p."remote"
  )''';

(DateTime?, int?) _cursor(String? after) {
  if (after?.split('-') case [final at, final id]) {
    if ((int.tryParse(at), int.tryParse(id)) case (final at?, final id?)) {
      return (DateTime.fromMicrosecondsSinceEpoch(at, isUtc: true), id);
    }
  }
  return (null, null);
}

Future<FeedItem?> _question(
  Session session,
  UuidValue viewer,
  FeedPost post,
  UuidValue id,
  Map<String, String> through,
) async {
  // SELECT … FROM "discussion_post" WHERE "id" = $1
  final question = await DiscussionPost.db.findById(session, id);
  final thread = question == null
      ? null
      : await PublicThread.of(session, question);
  if (thread == null) {
    return null;
  }
  final addresses = HalkyoneFederation.of(session.serverpod).addresses;
  final (post: it, :known) = thread.question;
  final FeedbackPerson? by;
  if (known.remote case final remote?) {
    // SELECT count(*) FROM "federation_block"
    //   WHERE "authUserId" = $1 AND "remote" = $2
    if (await FederationBlock.db.count(
          session,
          where: (t) => t.authUserId.equals(viewer) & t.remote.equals(remote),
        ) >
        0) {
      return null;
    }
    by = personElsewhere(known.name!, known.displayName);
  } else {
    if (await isBlockedHere(session, it.authUserId!, by: viewer)) {
      return null;
    }
    by = await personHere(session, it.authUserId!);
  }
  return FeedItem(
    id: post.id!,
    kind: 'question',
    by: by,
    through: _but(
      '${await thread.writerOf(thread.question, addresses)}',
      through,
    ),
    title: it.title,
    body: it.body,
    url: known.url,
    publicId: thread.studyset.published.publicId,
    studysetTitle: thread.studyset.path,
    questionId: it.id,
    writtenAt: it.createdAt,
    replies: const [],
  );
}

Future<FeedItem?> _release(
  Session session,
  UuidValue viewer,
  FeedPost post,
  Map<String, String> through,
) async {
  final addresses = HalkyoneFederation.of(session.serverpod).addresses;
  // SELECT … FROM "published_studyset" WHERE "id" = $1
  final published = await PublishedStudyset.db.findById(
    session,
    post.publishedStudysetId!,
  );
  final note = published == null
      ? null
      : await releaseNoteAt(
          session,
          addresses,
          published.publicId.uuid,
          post.version,
        );
  if (note == null ||
      await isBlockedHere(session, published!.authUserId, by: viewer)) {
    return null;
  }
  // SELECT … FROM "studyset_release"
  //   WHERE "publishedStudysetId" = $1 AND "version" = $2
  final release = (await StudysetRelease.db.findFirstRow(
    session,
    where: (t) =>
        t.publishedStudysetId.equals(published.id) &
        t.version.equals(post.version),
  ))!;
  final by = await personHere(session, published.authUserId);
  final writer = await federatedPerson(session, published.authUserId);
  return FeedItem(
    id: post.id!,
    kind: 'release',
    by: by,
    through: _but(
      writer == null ? null : '${addresses.actor(writer.actorId.uuid)}',
      through,
    ),
    title: release.title,
    body: ForeignText.read(
      plainToHtml(release.notes),
    ).rich(maxBytes: maxBodyBytes),
    url: '${note.note.url}',
    publicId: published.publicId,
    studysetTitle: release.title,
    version: release.version,
    writtenAt: release.releasedAt,
    replies: const [],
  );
}

/// The names in [through], by address, without who wrote it, at [writer].
List<String> _but(String? writer, Map<String, String> through) => [
  for (final MapEntry(key: source, value: name) in through.entries)
    if (source != writer) name,
]..sort();

/// Whether [by] and [person] have to do with each other no more: either
/// blocked the other.
Future<bool> isBlockedHere(
  Session session,
  UuidValue person, {
  required UuidValue by,
}) async =>
    // SELECT count(*) FROM "feedback_block" WHERE
    //   "authorId" = $1 AND "blockedId" = $2 OR …
    await FeedbackBlock.db.count(
      session,
      where: (t) =>
          (t.authorId.equals(by) & t.blockedId.equals(person)) |
          (t.authorId.equals(person) & t.blockedId.equals(by)),
    ) >
    0;

/// [person] of here, as their public profile shows them; null without one.
Future<FeedbackPerson?> personHere(Session session, UuidValue person) async {
  final profile = await profileOf(session, person);
  return profile == null
      ? null
      : FeedbackPerson(
          handle: profile.handle,
          displayName: profile.displayName,
          avatarUrl: profile.avatarUrl,
          agentOf: profile.agentOf,
        );
}
