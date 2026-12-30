import 'package:clock/clock.dart';
import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_federation_server/federation.dart';
import 'package:halkyone_halkyon_server/src/discussion/discussion_rules.dart';
import 'package:halkyone_halkyon_server/src/federation/federation_config.dart';
import 'package:halkyone_halkyon_server/src/federation/public_studysets.dart';
import 'package:halkyone_halkyon_server/src/federation/public_threads.dart';
import 'package:halkyone_halkyon_server/src/federation/rich_html.dart';
import 'package:halkyone_halkyon_server/src/federation/told_posts.dart';
import 'package:halkyone_halkyon_server/src/feed/feed_read.dart';
import 'package:halkyone_halkyon_server/src/feed/feed_thread.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart' hide Note;
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

// What people here answer to posts of other servers they are shown
// (ADR 0050): public, and always under somebody's post, as nobody posts from
// here without one.

/// How many of those somebody answered are told that they are gone at most.
const _maxAnswered = 100;

/// How often somebody answers in an hour.
final _repliesPerPerson = DatabaseRateLimiter(
  RateLimiterConfig(
    domain: 'feed_reply',
    source: 'per_person',
    maxAttempts: maxPostsAnHour,
    timeframe: const Duration(hours: 1),
  ),
);

/// What the address of the reply [id] is made of.
String replyObjectId(UuidValue id) => 'replies/${id.uuid}';

/// The reply [objectId] is the address of, as [replyObjectId] made it; null
/// for anything else.
UuidValue? replyIn(String objectId) {
  if (objectId.split('/') case ['replies', final id]) {
    try {
      return UuidValue.withValidation(id);
    } on FormatException {
      return null;
    }
  }
  return null;
}

/// Has [person] answer [post], a `FeedItem.id` of another server's post they
/// are shown, or with [comment] what somebody elsewhere replied to it, with
/// [text], for everyone to read. Throws a [FeedRefusedException], or a
/// [DiscussionRefusedException] for a [text] that is empty or too long.
Future<FeedReply> replyFor(
  Session session,
  UuidValue person,
  int post,
  String text, {
  int? comment,
}) async {
  if (!federatesOn(session.serverpod)) {
    throw FeedRefusedException(reason: FeedRefusal.notOffered);
  }
  if (!await federates(session, person)) {
    throw FeedRefusedException(reason: FeedRefusal.notVisible);
  }
  final body = checkedComment(text);
  final shown = await shownPost(session, person, post);
  final under = shown == null || comment == null
      ? null
      : await shownComment(session, person, shown.post, comment);
  if (shown == null || (comment != null && under == null)) {
    throw FeedRefusedException(reason: FeedRefusal.notFound);
  }
  if (!await _repliesPerPerson.tryRecordAttempt(session, key: person.uuid)) {
    throw FeedRefusedException(reason: FeedRefusal.tooOften);
  }
  await prepareToTell(session, person);
  final (post: answered, :group) = shown;
  return await session.db.transaction((transaction) async {
    // INSERT INTO "fediverse_reply" …
    final reply = await FediverseReply.db.insertRow(
      session,
      FediverseReply(
        authUserId: person,
        object: under?.uri ?? answered.uri,
        author: under?.remote ?? answered.remote!,
        name: under?.name ?? answered.name!,
        group: group,
        body: body,
        createdAt: clock.now().toUtc(),
      ),
      transaction: transaction,
    );
    final (:sender, :note) = (await _noteOf(session, reply, transaction))!;
    await HalkyoneFederation.of(session.serverpod).posts.post(
      session.federation(transaction),
      sender: sender,
      note: note,
      audience: const Audience.public(),
    );
    return replyView(reply);
  });
}

/// Takes back [id], a reply of [person]'s, here and wherever it was sent.
/// Throws a [NotFoundException] (`reply`) for one that isn't theirs.
Future<void> deleteReplyFor(
  Session session,
  UuidValue person,
  UuidValue id,
) => session.db.transaction((transaction) async {
  // DELETE FROM "fediverse_reply" WHERE "id" = $1 AND "authUserId" = $2
  final gone = await FediverseReply.db.deleteWhere(
    session,
    where: (t) => t.id.equals(id) & t.authUserId.equals(person),
    transaction: transaction,
  );
  if (gone.isEmpty) {
    throw NotFoundException(what: 'reply');
  }
  final sender = await federatedPerson(
    session,
    person,
    transaction: transaction,
  );
  if (federatesOn(session.serverpod) && sender != null) {
    await HalkyoneFederation.of(session.serverpod).posts.delete(
      session.federation(transaction),
      sender: sender.actorId.uuid,
      id: replyObjectId(id),
      audience: Audience.public(actors: _concernedBy(gone.single)),
    );
  }
});

/// What [person] answered to the posts at [objects], the oldest first, by
/// their addresses.
Future<Map<String, List<FeedReply>>> repliesOf(
  Session session,
  UuidValue person,
  Set<String> objects,
) async {
  final replies = <String, List<FeedReply>>{};
  if (objects.isNotEmpty) {
    // SELECT … FROM "fediverse_reply" WHERE "authUserId" = $1
    //   AND "object" = ANY($2) ORDER BY "createdAt"
    for (final reply in await FediverseReply.db.find(
      session,
      where: (t) => t.authUserId.equals(person) & t.object.inSet(objects),
      orderBy: (t) => t.createdAt,
    )) {
      (replies[reply.object] ??= []).add(replyView(reply));
    }
  }
  return replies;
}

/// How many of one's replies are listed at once.
const repliesPageSize = 50;

/// Everything [person] answered to other servers' posts, the latest first,
/// [repliesPageSize] after the one named [after]: also where the post isn't
/// shown to them any more, so that they can take it back.
Future<List<FeedReply>> allRepliesOf(
  Session session,
  UuidValue person, {
  UuidValue? after,
}) async => [
  // SELECT … FROM "fediverse_reply" WHERE "authUserId" = $1 AND "id" < $2
  //   ORDER BY "id" DESC LIMIT 50
  for (final reply in await FediverseReply.db.find(
    session,
    where: (t) => after == null
        ? t.authUserId.equals(person)
        : t.authUserId.equals(person) & (t.id < after),
    orderBy: (t) => t.id.desc(),
    limit: repliesPageSize,
  ))
    replyView(reply),
];

/// The reply [id] as other servers read it; null where there is none, or not
/// everyone may see it, as who wrote it isn't visible now.
Future<Map<String, Object?>?> replyDocument(
  Session session,
  UuidValue id, {
  Transaction? transaction,
}) async {
  // SELECT … FROM "fediverse_reply" WHERE "id" = $1
  final reply = await FediverseReply.db.findById(
    session,
    id,
    transaction: transaction,
  );
  final it = reply == null ? null : await _noteOf(session, reply, transaction);
  return it == null
      ? null
      : HalkyoneFederation.of(session.serverpod).posts.documentOf(
          it.note,
          sender: it.sender,
          audience: const Audience.public(),
        );
}

/// Whom [person] answered on other servers, before their replies are deleted
/// with [forgetReplies].
Future<Set<Uri>> answeredBy(
  Session session,
  UuidValue person, {
  required Transaction transaction,
}) async => {
  // SELECT … FROM "fediverse_reply" WHERE "authUserId" = $1
  //   ORDER BY "createdAt" DESC
  for (final reply in await FediverseReply.db.find(
    session,
    where: (t) => t.authUserId.equals(person),
    orderBy: (t) => t.createdAt.desc(),
    transaction: transaction,
  ))
    ..._concernedBy(reply),
}.take(_maxAnswered).toSet();

/// Forgets what [person], who is being deleted, answered to other servers'
/// posts.
Future<void> forgetReplies(
  Session session,
  UuidValue person, {
  required Transaction transaction,
}) async {
  // DELETE FROM "fediverse_reply" WHERE "authUserId" = $1
  await FediverseReply.db.deleteWhere(
    session,
    where: (t) => t.authUserId.equals(person),
    transaction: transaction,
  );
}

Set<Uri> _concernedBy(FediverseReply reply) => {
  Uri.parse(reply.author),
  if (reply.group case final group?) Uri.parse(group),
};

/// [reply] as who wrote it is shown it.
FeedReply replyView(FediverseReply reply) => FeedReply(
  id: reply.id!,
  text: reply.body,
  to: reply.name,
  post: reply.object,
  writtenAt: reply.createdAt,
);

/// [reply] as other servers read it, and which actor says so; null where who
/// wrote it isn't visible now.
Future<({String sender, Note note})?> _noteOf(
  Session session,
  FediverseReply reply,
  Transaction? transaction,
) async {
  final writer = reply.authUserId;
  final profile = await federates(session, writer, transaction: transaction)
      ? await profileOf(session, writer)
      : null;
  final sender = profile == null
      ? null
      : await federatedPerson(session, writer, transaction: transaction);
  if (sender == null) {
    return null;
  }
  final author = Uri.parse(reply.author);
  return (
    sender: sender.actorId.uuid,
    note: Note(
      id: replyObjectId(reply.id!),
      publishedAt: reply.createdAt,
      // It has no page of its own: only under the post, on its server.
      url: profilePageUrl(session.serverpod, profile!.handle),
      group: reply.group == null ? null : Uri.parse(reply.group!),
      inReplyTo: (object: Uri.parse(reply.object), author: author),
      text: NoteText(
        html: plainToHtml(reply.body),
        // So that their server tells them.
        mentions: [Mention(actor: author, name: reply.name)],
      ),
    ),
  );
}
