import 'dart:async';
import 'dart:io';

import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_halkyon_server/src/feedback/feedback_gather.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_offline_sync_server/serverpod_offline_sync_server.dart';

// Waking the devices whose people want to be notified of news (ADR 0054,
// D13): what is new in their inbox, and what those they follow and switched
// the bell on for posted. A push says only that something changed; the app
// then asks for its news itself.

/// Notes that there is news for [people], as far as a device of theirs is to
/// tell them. It counts once [transaction] does.
Future<void> noteNews(
  Session session,
  Set<UuidValue> people, {
  Transaction? transaction,
}) async {
  if (people.isEmpty) {
    return;
  }
  // SELECT … FROM "news_device" WHERE "authUserId" = ANY($1)
  final wanting = {
    for (final device in await NewsDevice.db.find(
      session,
      where: (t) => t.authUserId.inSet(people),
      transaction: transaction,
    ))
      device.authUserId,
  };
  if (wanting.isNotEmpty) {
    // INSERT INTO "news_due" …
    await NewsDue.db.insert(
      session,
      [for (final person in wanting) NewsDue(authUserId: person)],
      transaction: transaction,
    );
  }
}

/// Notes that something happened in the discussion [post] is in, which [by]
/// did, for everybody who follows it, as their inbox has it: the
/// studyset's author, who asked, and who wrote in it.
Future<void> noteDiscussionNews(
  Session session,
  DiscussionPost post, {
  UuidValue? by,
  Transaction? transaction,
}) async {
  // SELECT … FROM "published_studyset" WHERE "id" = $1
  final published = await PublishedStudyset.db.findById(
    session,
    post.publishedStudysetId,
    transaction: transaction,
  );
  final question = post.questionId ?? post.id!;
  // SELECT … FROM "discussion_post" WHERE "id" = $1 OR "questionId" = $1
  final posts = await DiscussionPost.db.find(
    session,
    where: (t) => t.id.equals(question) | t.questionId.equals(question),
    transaction: transaction,
  );
  await noteNews(
    session,
    {
      ?published?.authUserId,
      for (final each in posts) ?each.authUserId,
    }..remove(by),
    transaction: transaction,
  );
}

/// Notes that [post], which can be shown now, reached whoever follows where
/// it came from and switched the bell on for that before it did.
Future<void> noteFeedNews(
  Session session,
  int post, {
  Transaction? transaction,
}) => session.db.unsafeExecute(
  '''
INSERT INTO "news_due" ("authUserId")
SELECT DISTINCT f."authUserId"
FROM "feed_entry" e
JOIN "feed_follow" f ON f."source" = e."source" AND f."notifySince" <= e."at"
JOIN "news_device" d ON d."authUserId" = f."authUserId"
WHERE e."postId" = @post
''',
  parameters: QueryParameters.named({'post': post}),
  transaction: transaction,
);

/// How many of what somebody wrote last is looked at: a sync says that they
/// wrote, not what.
const _latest = 10;

/// Notes the reports, suggestions, replies and decisions that [merge], a
/// device's sync, may have brought, for whom they are to: the published
/// studyset's author, or who wrote the thread. A shared space's are to its
/// Owner and Editors.
Future<void> noteFeedbackNews(
  Session session,
  OfflineSyncReceivedMerge merge,
) async {
  if (!merge.affectedTables.any(
    const {'feedback_thread', 'feedback_message', 'feedback_decision'}.contains,
  )) {
    return;
  }
  final by = merge.syncingUserId;
  // SELECT … FROM "offline_sync_spaces" WHERE "uuidSpaceId" = $1
  final space = await OfflineSyncSpace.db.findFirstRow(
    session,
    where: (t) => t.uuidSpaceId.equals(merge.spaceUuid),
  );
  if (space == null) {
    return;
  }
  // SELECT … FROM "feedback_thread" WHERE "spaceId" = $1
  //   ORDER BY "id" DESC LIMIT 10
  final written = await FeedbackThread.db.find(
    session,
    where: (t) => t.spaceId.equals(space.id),
    orderBy: (t) => t.id.desc(),
    limit: _latest,
  );
  // SELECT … FROM "feedback_message", then "feedback_decision", likewise
  final repliedTo = {
    for (final message in await FeedbackMessage.db.find(
      session,
      where: (t) => t.spaceId.equals(space.id),
      orderBy: (t) => t.id.desc(),
      limit: _latest,
    ))
      message.threadId,
    for (final decision in await FeedbackDecision.db.find(
      session,
      where: (t) => t.spaceId.equals(space.id),
      orderBy: (t) => t.id.desc(),
      limit: _latest,
    ))
      decision.threadId,
  };
  // SELECT … FROM "feedback_thread" WHERE "id" = ANY($1)
  final threads = [
    ...written,
    if (repliedTo.isNotEmpty)
      ...await FeedbackThread.db.find(
        session,
        where: (t) => t.id.inSet(repliedTo),
      ),
  ];
  if (threads.isEmpty) {
    return;
  }
  await noteNews(
    session,
    {
      // SELECT … FROM "published_studyset" WHERE "publicId" = ANY($1)
      for (final published in await PublishedStudyset.db.find(
        session,
        where: (t) => t.publicId.inSet({
          for (final thread in threads) thread.publicationId,
        }),
      ))
        published.authUserId,
      // A person's own space bears their id.
      // SELECT … FROM "offline_sync_spaces" WHERE "id" = ANY($1)
      for (final space in await OfflineSyncSpace.db.find(
        session,
        where: (t) => t.id.inSet({
          for (final thread in threads) ?thread.spaceId,
        }),
      ))
        space.uuidSpaceId,
      // Those of a shared space name it in place of a published studyset.
      // SELECT … FROM "shared_space_member" WHERE "sharedSpaceId" = ANY($1)
      for (final members in (await membersOfSpaces(session, {
        for (final thread in threads)
          if (spaceFeedbackKinds.contains(thread.kind)) thread.publicationId,
      })).values)
        for (final MapEntry(key: member, value: role) in members.entries)
          if (role != SharedSpaceRole.viewer) member,
    }..remove(by),
  );
}

/// [noteFeedbackNews] on a session of the pod's own, as the sync's ends with
/// it; a failure is logged.
Future<void> noteFeedbackNewsAfterSync(
  Session syncing,
  OfflineSyncReceivedMerge merge,
) async {
  try {
    await syncing.serverpod.withSession(
      (session) => noteFeedbackNews(session, merge),
    );
  } on Object catch (error) {
    stderr.writeln('Noting news after a sync failed: $error');
  }
}

/// Wakes the devices of whomever there is news for, and returns how many
/// people that was.
Future<int> tellDueNews(Session session) async {
  // DELETE FROM "news_due" WHERE true RETURNING …
  final due = await NewsDue.db.deleteWhere(
    session,
    where: (t) => Constant.bool(true),
  );
  final people = {for (final each in due) each.authUserId};
  if (people.isNotEmpty) {
    // SELECT … FROM "news_device" WHERE "authUserId" = ANY($1)
    await wakeDevices(session, {
      for (final device in await NewsDevice.db.find(
        session,
        where: (t) => t.authUserId.inSet(people),
      ))
        device.sessionId: device.authUserId,
    });
  }
  return people.length;
}

/// Forgets the devices whose sessions ended; returns how many.
Future<int> forgetEndedNewsDevices(Session session) => session.db.unsafeExecute(
  'DELETE FROM "news_device" WHERE "sessionId" NOT IN '
  '(SELECT "id" FROM "serverpod_auth_core_session")',
);

/// Tells what news is due every few seconds.
final class NewsTeller {
  /// Starts telling for [_pod], which has started, after each `interval`.
  NewsTeller.start(
    this._pod, {
    Duration interval = const Duration(seconds: 5),
  }) {
    _telling = Timer.periodic(interval, (_) => _tell());
  }

  final Serverpod _pod;
  late final Timer _telling;
  Future<void>? _busy;

  void _tell() => _busy ??= _unfailing().whenComplete(() => _busy = null);

  Future<void> _unfailing() async {
    try {
      await _pod.withSession(tellDueNews);
    } on Object catch (error) {
      stderr.writeln('Telling of news failed: $error');
    }
  }

  /// Stops, once what is being told is.
  Future<void> stop() async {
    _telling.cancel();
    await _busy;
  }
}
