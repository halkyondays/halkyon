import 'package:clock/clock.dart';
import 'package:halkyone_federation_server/federation.dart';
import 'package:halkyone_halkyon_server/src/discussion/discussion_rules.dart';
import 'package:halkyone_halkyon_server/src/distribution/elsewhere.dart';
import 'package:halkyone_halkyon_server/src/federation/followers.dart';
import 'package:halkyone_halkyon_server/src/federation/foreign_posts.dart';
import 'package:halkyone_halkyon_server/src/federation/public_threads.dart';
import 'package:halkyone_halkyon_server/src/federation/rich_html.dart';
import 'package:halkyone_halkyon_server/src/feed/replies.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart' hide Note;
import 'package:halkyone_halkyon_server/src/news/news.dart';
import 'package:serverpod/serverpod.dart';

// What reaches those who follow somebody (ADR 0050). A post of another server
// is taken from its writer, whose server signed it. One passed on is only
// named by who does, so it is read from its own server (`FeedReader`) before
// anybody sees it. Of replies only the address is kept, and only under a post
// here (`feed_thread.dart`); what isn't for everyone isn't taken.

/// The most posts taken from one followed in an hour.
const maxEntriesAnHour = 100;

/// The most replies kept under a post.
const maxComments = 200;

/// How many characters of an article sent whole are kept: it is read where
/// it was published.
const maxArticleExcerpt = 500;

/// Takes in for their followers here what [received], a `Create`, says.
Future<void> takeIntoFeed(
  FederationContext context,
  ReceivedActivity received,
) async {
  final (:session, :transaction) = context;
  final ReceivedActivity(:object, :sender) = received;
  if (object?.id case final id?
      when object!.json['inReplyTo'] != null && isPostForEveryone(object)) {
    return await _nameComment(session, id, object, transaction!);
  }
  if (object?.id == null ||
      sender == null ||
      !isForFeed(object!) ||
      !await _mayAdd(session, received.senderId, transaction)) {
    return;
  }
  final post = await _kept(
    session,
    readPost(object, sender),
    transaction!,
  );
  await addToFeed(session, post, {'${sender.id}'}, transaction: transaction);
  await expectRelease(
    session,
    post.link,
    host: post.host,
    transaction: transaction,
  );
}

/// Takes in for the followers of who passes something on what [received], an
/// `Announce`, names.
Future<void> takeBoostIntoFeed(
  FederationContext context,
  ReceivedActivity received,
) async {
  final (:session, :transaction) = context;
  if (!await _mayAdd(session, received.senderId, transaction)) {
    return;
  }
  // Lemmy and Halkyon pass on whole activities, everybody else posts. What is
  // in it proves nothing: it only spares reading what wouldn't be shown.
  final carried = received.activity.objects('object').firstOrNull;
  final isActivity = carried != null && carried.json.containsKey('object');
  final uri = isActivity ? carried.uri('object') : received.objectId;
  if (uri == null) {
    return;
  }
  if (isActivity && carried.type != 'Create') {
    if (const {'Update', 'Delete'}.contains(carried.type)) {
      await _askAgain(session, uri, transaction);
      // UPDATE "feed_post" SET "dueAt" = $1
      //   WHERE "uri" = $2 AND "remote" IS NOT NULL AND "dueAt" IS NULL
      await FeedPost.db.updateWhere(
        session,
        columnValues: (t) => [t.dueAt(clock.now().toUtc()), t.attempts(0)],
        where: (t) =>
            t.uri.equals('$uri') &
            t.remote.notEquals(null) &
            t.dueAt.equals(null),
        transaction: transaction,
      );
    }
    return;
  }
  final object = isActivity ? carried.objects('object').firstOrNull : carried;
  if (object?.json['inReplyTo'] != null) {
    return await _nameComment(session, uri, object!, transaction!);
  }
  final server = HalkyoneFederation.of(session.serverpod);
  final FeedPost post;
  if (isSameOrigin(uri, server.addresses.origin)) {
    // Our own, which needs no reading.
    final own = await _find(session, '$uri', transaction);
    if (own == null) {
      return;
    }
    post = own;
  } else {
    final now = clock.now().toUtc();
    post = await _kept(
      session,
      FeedPost(uri: '$uri', writtenAt: now, dueAt: now),
      transaction!,
      isWhole: false,
    );
  }
  await addToFeed(
    session,
    post,
    {'${received.senderId}'},
    activity: '${received.activity.id}',
    transaction: transaction!,
  );
}

/// Takes in that a post says something else, which [received], an `Update`,
/// tells.
Future<void> takeEditIntoFeed(
  FederationContext context,
  ReceivedActivity received,
) async {
  final (:session, :transaction) = context;
  final ReceivedActivity(:object, :sender) = received;
  if (object?.id case final id?) {
    await _askAgain(session, id, transaction, by: received.senderId);
  }
  final known = object?.id == null
      ? null
      : await _find(session, '${object!.id}', transaction);
  if (known == null || known.remote != '${received.senderId}') {
    return;
  }
  if (!isForFeed(object!) || sender == null) {
    // DELETE FROM "feed_post" WHERE "id" = $1
    await FeedPost.db.deleteRow(session, known, transaction: transaction);
    return;
  }
  // UPDATE "feed_post" SET … WHERE "id" = $1
  await FeedPost.db.updateRow(
    session,
    readPost(object, sender).copyWith(id: known.id),
    transaction: transaction,
  );
}

/// Takes in that a post is gone, or everybody's of an actor who is, which
/// [received], a `Delete`, tells.
Future<void> takeDeletionFromFeed(
  FederationContext context,
  ReceivedActivity received,
) async {
  final (:session, :transaction) = context;
  final sender = '${received.senderId}';
  final id = received.objectId;
  if (id == received.senderId) {
    // DELETE FROM "feed_post" WHERE "remote" = $1
    await FeedPost.db.deleteWhere(
      session,
      where: (t) => t.remote.equals(sender),
      transaction: transaction,
    );
    // DELETE FROM "feed_comment" WHERE "remote" = $1
    await FeedComment.db.deleteWhere(
      session,
      where: (t) => t.remote.equals(sender),
      transaction: transaction,
    );
    await forgetSource(session, sender, transaction: transaction);
  } else if (id != null) {
    // DELETE FROM "feed_post" WHERE "remote" = $1 AND "uri" = $2
    await FeedPost.db.deleteWhere(
      session,
      where: (t) => t.remote.equals(sender) & t.uri.equals('$id'),
      transaction: transaction,
    );
    // DELETE FROM "feed_comment" WHERE "remote" = $1 AND "uri" = $2
    await FeedComment.db.deleteWhere(
      session,
      where: (t) => t.remote.equals(sender) & t.uri.equals('$id'),
      transaction: transaction,
    );
  }
}

/// Has the reply at [uri], if it is under a post here and is [by] whoever says
/// so, read again before anybody sees it.
Future<void> _askAgain(
  Session session,
  Uri uri,
  Transaction? transaction, {
  Uri? by,
}) async {
  // UPDATE "feed_comment" SET "askedAt" = NULL
  //   WHERE "uri" = $1 [AND "remote" = $2]
  await FeedComment.db.updateWhere(
    session,
    columnValues: (t) => [t.askedAt(null)],
    where: (t) => by == null
        ? t.uri.equals('$uri')
        : t.uri.equals('$uri') & t.remote.equals('$by'),
    transaction: transaction,
  );
}

/// Keeps where the reply [object] is, at [uri], if it is under a post here. It
/// is read when somebody asks for it.
Future<void> _nameComment(
  Session session,
  Uri uri,
  ApObject object,
  Transaction transaction,
) async {
  final to = object.uri('inReplyTo');
  if (to == null ||
      isSameOrigin(
        uri,
        HalkyoneFederation.of(session.serverpod).addresses.origin,
      )) {
    return;
  }
  final post = await postAbove(session, to, transaction: transaction);
  if (post != null) {
    await nameComments(
      session,
      post,
      {uri},
      inReplyTo: to,
      transaction: transaction,
    );
  }
}

/// The post here that what is at [uri] is, or is a reply to, whether that was
/// written elsewhere or here; null for none.
Future<int?> postAbove(
  Session session,
  Uri uri, {
  Transaction? transaction,
}) async {
  final objectId = HalkyoneFederation.of(
    session.serverpod,
  ).addresses.objectAt(uri);
  var at = '$uri';
  if (objectId != null) {
    final id = replyIn(objectId);
    // SELECT … FROM "fediverse_reply" WHERE "id" = $1
    final reply = id == null
        ? null
        : await FediverseReply.db.findById(
            session,
            id,
            transaction: transaction,
          );
    if (reply == null) {
      return null;
    }
    at = reply.object;
  }
  return (await _find(session, at, transaction))?.id ??
      // SELECT … FROM "feed_comment" WHERE "uri" = $1
      (await FeedComment.db.findFirstRow(
        session,
        where: (t) => t.uri.equals(at),
        transaction: transaction,
      ))?.postId;
}

/// Keeps that there are replies to [post] at [uris], where there aren't
/// [maxComments] already.
Future<void> nameComments(
  Session session,
  int post,
  Set<Uri> uris, {
  Uri? inReplyTo,
  Transaction? transaction,
}) async {
  // SELECT count(*) FROM "feed_comment" WHERE "postId" = $1
  final free =
      maxComments -
      await FeedComment.db.count(
        session,
        where: (t) => t.postId.equals(post),
        transaction: transaction,
      );
  if (free > 0 && uris.isNotEmpty) {
    // INSERT INTO "feed_comment" … ON CONFLICT DO NOTHING
    await FeedComment.db.insert(
      session,
      [
        for (final uri in uris.take(free))
          FeedComment(
            postId: post,
            uri: '$uri',
            inReplyTo: inReplyTo?.toString(),
            writtenAt: clock.now().toUtc(),
          ),
      ],
      ignoreConflicts: true,
      transaction: transaction,
    );
  }
}

/// Takes in that something is passed on no longer, which [received], an
/// `Undo`, tells.
Future<void> takeBackFromFeed(
  FederationContext context,
  ReceivedActivity received,
) async {
  final (:session, :transaction) = context;
  if (received.objectId case final activity?) {
    // DELETE FROM "feed_entry" WHERE "source" = $1 AND "activity" = $2
    await FeedEntry.db.deleteWhere(
      session,
      where: (t) =>
          t.source.equals('${received.senderId}') &
          t.activity.equals('$activity'),
      transaction: transaction,
    );
  }
}

/// Takes in that somebody followed has another address now, which
/// [received], a `Move`, tells, once the follows went along.
Future<void> takeMoveIntoFeed(
  FederationContext context,
  ReceivedActivity received,
) async {
  final (:session, :transaction) = context;
  final from = '${received.senderId}';
  final to = received.activity.uri('target');
  if (to == null) {
    return;
  }
  final server = HalkyoneFederation.of(session.serverpod);
  // SELECT … FROM "feed_follow" WHERE "source" = $1
  for (final follow in await FeedFollow.db.find(
    session,
    where: (t) => t.source.equals(from),
    transaction: transaction,
  )) {
    final person = await federatedPerson(
      session,
      follow.authUserId,
      transaction: transaction,
    );
    final remote =
        person == null ||
            await server.following(context, person.actorId.uuid, to) == null
        ? null
        : await server.knownActor(context, to);
    if (remote == null) {
      // Nothing proved it.
      continue;
    }
    // SELECT count(*) FROM "feed_follow"
    //   WHERE "authUserId" = $1 AND "source" = $2
    if (await FeedFollow.db.count(
          session,
          where: (t) =>
              t.authUserId.equals(follow.authUserId) & t.source.equals('$to'),
          transaction: transaction,
        ) >
        0) {
      await FeedFollow.db.deleteRow(session, follow, transaction: transaction);
    } else {
      // UPDATE "feed_follow" SET … WHERE "id" = $1
      await FeedFollow.db.updateRow(
        session,
        followOf(remote, by: follow.authUserId).copyWith(
          id: follow.id,
          createdAt: follow.createdAt,
        ),
        transaction: transaction,
      );
    }
  }
}

/// That [by] follows [remote].
FeedFollow followOf(RemoteActor remote, {required UuidValue by}) => FeedFollow(
  authUserId: by,
  source: '${remote.id}',
  host: remote.id.host.toLowerCase(),
  kind: remote.type != 'Group'
      ? 'person'
      // What another Halkyon says of its studysets (`HalkyonActors`).
      : remote.json.containsKey('studysets')
      ? 'studyset'
      : 'group',
  name: nameOf(remote),
  // A studyset's is its whole path.
  displayName: oneLine(remote.text('name') ?? '', length: 200),
  url:
      '${remote.uris('url').where((url) => isSameOrigin(url, remote.id)).firstOrNull ?? remote.id}',
  createdAt: clock.now().toUtc(),
);

/// Whether [object] is shown to followers: a post for everyone that replies
/// to nothing.
bool isForFeed(ApObject object) =>
    isPostForEveryone(object) && object.json['inReplyTo'] == null;

/// What [object], by [author], says, as it is kept.
FeedPost readPost(ApObject object, RemoteActor author) {
  final id = object.id!;
  final title = titleFrom((object.text('name') ?? '').trim(), maxTitleLength);
  final url = object
      .uris('url')
      .where((url) => isSameOrigin(url, id))
      .firstOrNull;
  final now = clock.now().toUtc();
  final written = object.time('published');
  final text = foreignTextOf(object);
  return FeedPost(
    uri: '$id',
    remote: '${author.id}',
    host: author.id.host.toLowerCase(),
    name: nameOf(author),
    displayName: displayNameOf(author),
    title: title.isEmpty ? null : title,
    body:
        (object.type == 'Article' && text.plain.length > maxArticleExcerpt
                ? ForeignText.read(
                    plainToHtml(firstCharacters(text.plain, maxArticleExcerpt)),
                  )
                : text)
            .rich(maxBytes: maxBodyBytes),
    url: '${url ?? id}',
    link: object.type == 'Article' ? null : _linkOf(object)?.toString(),
    topics: [
      for (final group in object.uris('audience').take(1)) '|$group|',
    ].join(),
    writtenAt: written == null || written.isAfter(now) ? now : written,
  );
}

/// What [object] links to first that is no name, hashtag or picture.
Uri? _linkOf(ApObject object) {
  for (final attachment in object.objects('attachment').take(8)) {
    // As Lemmy says what a post is about.
    if (attachment.type == 'Link' || attachment.type == 'Page') {
      if (attachment.uri('href') ?? attachment.uri('url') case final link?) {
        return link;
      }
    }
  }
  final named = {
    for (final tag in object.objects('tag')) ?uriOf(tag.json['href']),
  };
  for (final link in linksIn(object.html('content') ?? '')) {
    final uri = uriOf(link);
    if (uri != null && !named.contains(uri)) {
      return uri;
    }
  }
  return null;
}

/// Shows [post] to whoever follows any of [sources], through [activity] where
/// one passed it on.
Future<void> addToFeed(
  Session session,
  FeedPost post,
  Set<String> sources, {
  required Transaction transaction,
  String? activity,
}) async {
  final now = clock.now().toUtc();
  // INSERT INTO "feed_entry" … ON CONFLICT DO NOTHING
  await FeedEntry.db.insert(
    session,
    [
      for (final source in sources)
        FeedEntry(
          postId: post.id!,
          source: source,
          activity: activity,
          at: now,
        ),
    ],
    ignoreConflicts: true,
    transaction: transaction,
  );
  if (post.remote != null || post.questionId != null || post.version != null) {
    await noteFeedNews(session, post.id!, transaction: transaction);
  }
}

/// Shows the question of [thread] to whoever here follows who asked it, the
/// studyset it is about, or one that is inside of.
Future<void> addQuestionToFeed(
  Session session,
  PublicThread thread, {
  required Transaction transaction,
}) async {
  final addresses = HalkyoneFederation.of(session.serverpod).addresses;
  final (post: question, :known) = thread.question;
  final topics = [
    for (final part in [...thread.studyset.above, thread.studyset.part])
      '${addresses.actor(part.actorId.uuid)}',
  ];
  final post = await _kept(
    session,
    FeedPost(
      uri: known.uri,
      questionId: question.id,
      topics: '|${topics.join('|')}|',
      writtenAt: question.createdAt,
    ),
    transaction,
  );
  await addToFeed(
    session,
    post,
    {...topics, '${await thread.writerOf(thread.question, addresses)}'},
    transaction: transaction,
  );
}

/// Shows release [version] of [published], whose post is at [uri], to whoever
/// here follows any of [sources].
Future<void> addReleaseToFeed(
  Session session, {
  required PublishedStudyset published,
  required int version,
  required Uri uri,
  required Set<Uri> sources,
  required Transaction transaction,
}) async {
  final post = await _kept(
    session,
    FeedPost(
      uri: '$uri',
      publishedStudysetId: published.id,
      version: version,
      writtenAt: clock.now().toUtc(),
    ),
    transaction,
  );
  await addToFeed(
    session,
    post,
    {for (final source in sources) '$source'},
    transaction: transaction,
  );
}

/// Has nobody here follow [source] any more, which is gone.
Future<void> forgetSource(
  Session session,
  String source, {
  Transaction? transaction,
}) async {
  // DELETE FROM "feed_follow" WHERE "source" = $1
  await FeedFollow.db.deleteWhere(
    session,
    where: (t) => t.source.equals(source),
    transaction: transaction,
  );
  // DELETE FROM "feed_entry" WHERE "source" = $1
  await FeedEntry.db.deleteWhere(
    session,
    where: (t) => t.source.equals(source),
    transaction: transaction,
  );
}

/// Has nobody here follow anybody at [domain] or below it any more, which is
/// blocked, and forgets what they posted.
Future<void> forgetServer(
  Session session,
  String domain, {
  required Transaction transaction,
}) async {
  // DELETE FROM "feed_follow" WHERE "host" = $1 OR "host" LIKE $2
  await FeedFollow.db.deleteWhere(
    session,
    where: (t) => t.host.equals(domain) | t.host.like('%.$domain'),
    transaction: transaction,
  );
  // DELETE FROM "feed_post" WHERE "host" = $1 OR "host" LIKE $2
  await FeedPost.db.deleteWhere(
    session,
    where: (t) => t.host.equals(domain) | t.host.like('%.$domain'),
    transaction: transaction,
  );
  // DELETE FROM "feed_comment" WHERE "host" = $1 OR "host" LIKE $2
  await FeedComment.db.deleteWhere(
    session,
    where: (t) => t.host.equals(domain) | t.host.like('%.$domain'),
    transaction: transaction,
  );
}

/// Whether somebody here follows [source], which hasn't sent as much as an
/// hour allows.
Future<bool> _mayAdd(
  Session session,
  Uri source,
  Transaction? transaction,
) async {
  final since = clock.now().toUtc().subtract(const Duration(hours: 1));
  // SELECT count(*) FROM "feed_follow" WHERE "source" = $1
  return await FeedFollow.db.count(
            session,
            where: (t) => t.source.equals('$source'),
            transaction: transaction,
          ) >
          0 &&
      // SELECT count(*) FROM "feed_entry" WHERE "source" = $1 AND "at" > $2
      await FeedEntry.db.count(
            session,
            where: (t) => t.source.equals('$source') & (t.at > since),
            transaction: transaction,
          ) <
          maxEntriesAnHour;
}

Future<FeedPost?> _find(
  Session session,
  String uri,
  Transaction? transaction,
) =>
    // SELECT … FROM "feed_post" WHERE "uri" = $1
    FeedPost.db.findFirstRow(
      session,
      where: (t) => t.uri.equals(uri),
      transaction: transaction,
    );

/// [post] as it is kept: the one at its address already, or [post] itself,
/// which also takes the place of one only named so far where it [isWhole].
Future<FeedPost> _kept(
  Session session,
  FeedPost post,
  Transaction transaction, {
  bool isWhole = true,
}) async {
  // INSERT INTO "feed_post" … ON CONFLICT DO NOTHING
  final inserted = await FeedPost.db.insert(
    session,
    [post],
    ignoreConflicts: true,
    transaction: transaction,
  );
  if (inserted.isNotEmpty) {
    return inserted.single;
  }
  final known = (await _find(session, post.uri, transaction))!;
  final isNamedOnly =
      known.remote == null && known.questionId == null && known.version == null;
  if (!isWhole || !isNamedOnly) {
    return known;
  }
  // UPDATE "feed_post" SET … WHERE "id" = $1
  return await FeedPost.db.updateRow(
    session,
    post.copyWith(id: known.id),
    transaction: transaction,
  );
}
