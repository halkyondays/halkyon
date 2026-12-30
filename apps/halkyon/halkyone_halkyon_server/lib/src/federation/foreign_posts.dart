import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:halkyone_federation_server/federation.dart';
import 'package:halkyone_halkyon_server/src/discussion/discussion_delete.dart';
import 'package:halkyone_halkyon_server/src/discussion/discussion_rules.dart';
import 'package:halkyone_halkyon_server/src/federation/followers.dart';
import 'package:halkyone_halkyon_server/src/federation/intake_limit.dart';
import 'package:halkyone_halkyon_server/src/federation/public_studysets.dart';
import 'package:halkyone_halkyon_server/src/federation/public_threads.dart';
import 'package:halkyone_halkyon_server/src/federation/rich_html.dart';
import 'package:halkyone_halkyon_server/src/federation/told_posts.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart' hide Note;
import 'package:halkyone_halkyon_server/src/news/news.dart';
import 'package:serverpod/serverpod.dart';

// What people on other servers write in discussions (ADR 0050): a reply to
// something of a discussion everyone may see, or a question put to a
// studyset, by naming it or, as Lemmy does, by posting in it. Only what is
// for everyone is taken: a reply for followers alone, or for one person, is
// neither kept nor shown.

/// The most posts taken from one server in an hour, and the most changes to
/// them; its domain counts, whatever is below it ([IntakeLimit]).
const maxPostsAnHourPerServer = 300;

/// The most changes to their posts taken from one person in an hour.
const maxEditsAnHour = 60;

/// The longest activity passed on to the followers of a studyset, as JSON:
/// its sender may write into it whatever they like.
const maxPassedOnLength = 64 * 1024;

/// The kinds of object that are posts; polls and videos aren't.
const _postTypes = {'Note', 'Page', 'Article'};

/// Takes in the post [received], a `Create`, tells of.
Future<void> takePost(
  FederationContext context,
  ReceivedActivity received,
) async {
  final (:session, :transaction) = context;
  final object = received.object;
  final sender = received.sender;
  final id = object?.id;
  if (object == null ||
      sender == null ||
      id == null ||
      !isPostForEveryone(object) ||
      sender.type == 'Group' ||
      await _known(session, id, transaction) != null) {
    return;
  }
  final replyTo = object.json['inReplyTo'] == null
      ? null
      : object.uri('inReplyTo');
  final DiscussionPost post;
  final PublicStudyset studyset;
  final concerned = <UuidValue>{};
  if (object.json['inReplyTo'] == null) {
    final asked = await _askedAbout(session, object, transaction);
    if (asked == null) {
      return;
    }
    studyset = asked;
    post = await _question(session, asked, transaction);
  } else {
    final on = replyTo == null
        ? null
        : await _known(session, replyTo, transaction);
    // SELECT … FROM "discussion_post" WHERE "id" = $1
    final parent = on == null
        ? null
        : await DiscussionPost.db.findById(
            session,
            on.postId,
            transaction: transaction,
          );
    final question = parent == null || parent.kind == 'question'
        ? parent
        : await DiscussionPost.db.findById(
            session,
            parent.questionId!,
            transaction: transaction,
          );
    final thread = question == null
        ? null
        : await PublicThread.of(session, question, transaction: transaction);
    if (thread == null || await thread.find(parent!) == null) {
      return;
    }
    studyset = thread.studyset;
    concerned.addAll([?question!.authUserId, ?parent.authUserId]);
    post = _reply(question, parent);
  }
  if (await _isRefused(
    session,
    sender,
    {...concerned, studyset.published.authUserId},
    transaction,
  )) {
    return;
  }
  final said = _saying(object, post);
  if (said == null) {
    return;
  }
  // INSERT INTO "discussion_post" …
  final kept = await DiscussionPost.db.insertRow(
    session,
    said,
    transaction: transaction,
  );
  final uris = object.uris('url');
  // INSERT INTO "fediverse_post" …
  await FediversePost.db.insertRow(
    session,
    FediversePost(
      postId: kept.id!,
      uri: '$id',
      remote: '${sender.id}',
      host: sender.id.host.toLowerCase(),
      name: nameOf(sender),
      displayName: displayNameOf(sender),
      // Never somewhere else than where it is.
      url: '${uris.where((url) => isSameOrigin(url, id)).firstOrNull ?? id}',
      at: kept.createdAt,
      boosts: const {},
    ),
    transaction: transaction,
  );
  await _markActive(session, kept, transaction);
  await noteDiscussionNews(session, kept, transaction: transaction);
  if (_mayPassOn(received)) {
    await passOn(
      session,
      received.activity.json,
      within: [studyset.part, ...studyset.above],
      transaction: transaction!,
    );
  }
  if (kept.kind == 'question') {
    final thread = await PublicThread.of(
      session,
      kept,
      transaction: transaction,
    );
    await showQuestion(session, thread!, transaction: transaction!);
  }
}

/// Takes in that a post says something else, which [received], an `Update`,
/// tells.
Future<void> takeEdit(
  FederationContext context,
  ReceivedActivity received,
) async {
  final (:session, :transaction) = context;
  final object = received.object;
  final id = object?.id;
  final known = id == null ? null : await _known(session, id, transaction);
  if (object == null ||
      known == null ||
      known.remote != '${received.senderId}') {
    return;
  }
  final post = (await DiscussionPost.db.findById(
    session,
    known.postId,
    transaction: transaction,
  ))!;
  final said = isPostForEveryone(object) ? _saying(object, post) : null;
  if (said == null) {
    // Nothing is left that everyone may read.
    return await _delete(session, post, received, transaction!);
  }
  final limit = IntakeLimit.of(session.serverpod);
  if (limit.isTooMuch('edits', known.remote!, anHour: maxEditsAnHour) ||
      limit.isTooMuch(
        'edits by server',
        domainOf(known.host ?? ''),
        anHour: maxPostsAnHourPerServer,
      )) {
    return;
  }
  final now = clock.now().toUtc();
  // UPDATE "discussion_post" SET "title", "body", "editedAt" WHERE "id"
  await DiscussionPost.db.updateRow(
    session,
    said.copyWith(editedAt: now),
    columns: (t) => [t.title, t.body, t.editedAt],
    transaction: transaction,
  );
  await _passOnIn(session, post, received, transaction!);
}

/// Takes in that a post is gone, or everybody's of an actor who is, which
/// [received], a `Delete`, tells.
Future<void> takeDeletion(
  FederationContext context,
  ReceivedActivity received,
) async {
  final (:session, :transaction) = context;
  final id = received.objectId;
  if (id == null) {
    return;
  }
  final sender = '${received.senderId}';
  // SELECT … FROM "fediverse_post"
  //   WHERE "remote" = $1 [AND "uri" = $2] ORDER BY "id" DESC
  for (final known in await FediversePost.db.find(
    session,
    where: (t) => id == received.senderId
        ? t.remote.equals(sender)
        : t.remote.equals(sender) & t.uri.equals('$id'),
    // Replies before what they are under.
    orderByList: (t) => [t.id.desc()],
    transaction: transaction,
  )) {
    final post = await DiscussionPost.db.findById(
      session,
      known.postId,
      transaction: transaction,
    );
    if (post != null) {
      await _delete(session, post, received, transaction!);
    }
  }
}

Future<void> _delete(
  Session session,
  DiscussionPost post,
  ReceivedActivity received,
  Transaction transaction,
) async {
  if (received.type == 'Delete') {
    await _passOnIn(session, post, received, transaction);
  }
  await deleteDiscussionPost(session, post, transaction: transaction);
}

/// Has the studysets [post] is asked in pass [received] on, where everyone
/// may see it.
Future<void> _passOnIn(
  Session session,
  DiscussionPost post,
  ReceivedActivity received,
  Transaction transaction,
) async {
  final question = post.kind == 'question'
      ? post
      : (await DiscussionPost.db.findById(
          session,
          post.questionId!,
          transaction: transaction,
        ))!;
  final thread = await PublicThread.of(
    session,
    question,
    transaction: transaction,
  );
  if (thread != null &&
      _mayPassOn(received) &&
      await thread.find(post) != null) {
    await passOn(
      session,
      received.activity.json,
      within: thread.studysets,
      transaction: transaction,
    );
  }
}

bool _mayPassOn(ReceivedActivity received) =>
    jsonEncode(received.activity.json).length <= maxPassedOnLength;

/// Whether [object] is a post anybody may read.
bool isPostForEveryone(ApObject object) =>
    _postTypes.contains(object.type) && object.isPublic;

Future<FediversePost?> _known(
  Session session,
  Uri uri,
  Transaction? transaction,
) =>
    // SELECT … FROM "fediverse_post" WHERE "uri" = $1
    FediversePost.db.findFirstRow(
      session,
      where: (t) => t.uri.equals('$uri'),
      transaction: transaction,
    );

/// The studyset [object] is put to, the innermost where it names several;
/// null for none that everyone may see.
Future<PublicStudyset?> _askedAbout(
  Session session,
  ApObject object,
  Transaction? transaction,
) async {
  final named = HalkyoneFederation.of(
    session.serverpod,
  ).posts.addressedHere(object);
  PublicStudyset? asked;
  for (final identifier in named.take(10)) {
    final studyset = await publicStudysetOf(
      session,
      UuidValue.fromString(identifier),
      transaction: transaction,
    );
    if (studyset != null &&
        !studyset.isGone &&
        (asked == null || studyset.above.length > asked.above.length)) {
      asked = studyset;
    }
  }
  return asked;
}

Future<DiscussionPost> _question(
  Session session,
  PublicStudyset studyset,
  Transaction? transaction,
) async {
  // SELECT … FROM "studyset_release" WHERE "publishedStudysetId" = $1
  //   ORDER BY "version" DESC LIMIT 1
  final release = await StudysetRelease.db.findFirstRow(
    session,
    where: (t) => t.publishedStudysetId.equals(studyset.published.id),
    orderByList: (t) => [t.version.desc()],
    transaction: transaction,
  );
  final now = clock.now().toUtc();
  final topics = [
    for (final part in [...studyset.above, studyset.part]) part.studysetId.uuid,
  ];
  return DiscussionPost(
    publishedStudysetId: studyset.published.id!,
    kind: 'question',
    targetKind: 'studyset',
    targetItem: studyset.part.studysetId.uuid,
    targetVersion: release!.version,
    topics: '|${topics.join('|')}|',
    body: '',
    createdAt: now,
    activeAt: now,
  );
}

/// A reply to [parent] in [question]: to the question an answer, to anything
/// under it a comment beside or on it.
DiscussionPost _reply(DiscussionPost question, DiscussionPost parent) {
  final now = clock.now().toUtc();
  return DiscussionPost(
    publishedStudysetId: question.publishedStudysetId,
    kind: parent.kind == 'question' ? 'answer' : 'comment',
    questionId: question.id,
    parentId: switch (parent.kind) {
      'question' => null,
      'answer' => parent.id,
      _ => parent.parentId,
    },
    body: '',
    createdAt: now,
    activeAt: now,
  );
}

/// [post] saying what [object] does; null for nothing.
DiscussionPost? _saying(ApObject object, DiscussionPost post) {
  final text = foreignTextOf(object);
  final isQuestion = post.kind == 'question';
  final named = isQuestion ? (object.text('name') ?? '').trim() : '';
  if (text.isEmpty && named.isEmpty) {
    return null;
  }
  final title = named.isEmpty
      ? titleFrom(text.plain, maxTitleLength)
      : titleFrom(named, maxTitleLength);
  return post.copyWith(
    title: isQuestion ? title : null,
    body: switch (post.kind) {
      'comment' => text.plain,
      // What the title says already isn't said twice.
      'question' when named.isEmpty && text.plain == title => ForeignText.read(
        '',
      ).rich(maxBytes: maxBodyBytes),
      _ => text.rich(maxBytes: maxBodyBytes),
    },
  );
}

/// Whether [sender] may not write: blocked by one of [people], or having
/// written as much as an hour allows, them or their server.
Future<bool> _isRefused(
  Session session,
  RemoteActor sender,
  Set<UuidValue> people,
  Transaction? transaction,
) async {
  // SELECT count(*) FROM "federation_block"
  //   WHERE "remote" = $1 AND "authUserId" = ANY($2)
  if (await FederationBlock.db.count(
        session,
        where: (t) =>
            t.remote.equals('${sender.id}') & t.authUserId.inSet(people),
        transaction: transaction,
      ) >
      0) {
    return true;
  }
  final since = clock.now().toUtc().subtract(const Duration(hours: 1));
  // SELECT count(*) FROM "fediverse_post" WHERE "remote" = $1 AND "at" > $2
  final theirs = await FediversePost.db.count(
    session,
    where: (t) => t.remote.equals('${sender.id}') & (t.at > since),
    transaction: transaction,
  );
  return theirs >= maxPostsAnHour ||
      IntakeLimit.of(session.serverpod).isTooMuch(
        'posts by server',
        domainOf(sender.id.host),
        anHour: maxPostsAnHourPerServer,
      );
}

Future<void> _markActive(
  Session session,
  DiscussionPost post,
  Transaction? transaction,
) async {
  if (post.questionId case final question?) {
    // UPDATE "discussion_post" SET "activeAt" = $1 WHERE "id" = $2
    await DiscussionPost.db.updateWhere(
      session,
      columnValues: (t) => [t.activeAt(post.createdAt)],
      where: (t) => t.id.equals(question),
      transaction: transaction,
    );
  }
}

/// The text of [object], a post of another server, behind its warning where
/// it has one, with what is attached to it as links.
ForeignText foreignTextOf(ApObject object) {
  final warning = switch (object.html('summary')) {
    final html? => ForeignText.read(html).plain,
    null => '',
  };
  return ForeignText.read(
    object.html('content') ?? '',
    warning: warning.isEmpty ? null : titleFrom(warning, maxTitleLength),
    attachments: [
      for (final attachment in object.objects('attachment').take(8))
        if (attachment.uris('url').firstOrNull ??
                attachment.uris('href').firstOrNull
            case final url?)
          (
            url: url,
            name: switch (attachment.text('name')?.trim()) {
              null || '' => null,
              final name => titleFrom(name, 500),
            },
          ),
    ],
  );
}
