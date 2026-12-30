import 'dart:convert';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';
import 'package:halkyone_federation_server/federation.dart';
import 'package:halkyone_halkyon_distribution/halkyone_halkyon_distribution.dart';
import 'package:halkyone_halkyon_server/src/asset/asset_endpoint.dart';
import 'package:halkyone_halkyon_server/src/distribution/elsewhere.dart';
import 'package:halkyone_halkyon_server/src/distribution/release_serving.dart';
import 'package:halkyone_halkyon_server/src/distribution/studyset_sources.dart';
import 'package:halkyone_halkyon_server/src/federation/federation_config.dart';
import 'package:halkyone_halkyon_server/src/federation/followers.dart';
import 'package:halkyone_halkyon_server/src/federation/intake_limit.dart';
import 'package:halkyone_halkyon_server/src/federation/public_studysets.dart';
import 'package:halkyone_halkyon_server/src/federation/public_threads.dart';
import 'package:halkyone_halkyon_server/src/federation/told_posts.dart';
import 'package:halkyone_halkyon_server/src/feed/feed_read.dart'
    show personHere;
import 'package:halkyone_halkyon_server/src/generated/protocol.dart' hide Note;
import 'package:halkyone_halkyon_server/src/news/news.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

// Reports and suggestions between instances (ADR 0005, rule 6; ADR 0065):
// written here, on studysets of others, and received, on those published
// here. The writer's instance sends the author what the writer said, the
// author's what the author did: signed, to the other alone, and each time
// all of that side, so that nothing hangs on what arrives first. Both are an
// `Offer`, which no other software takes for a post: of a `Ticket`, as
// ForgeFed calls such a thing, and of the `Note` answering it.

/// The longest a thread's payload is, in bytes: a card with much on it. Files
/// aren't in it, only named.
const maxFeedbackBytes = 128 * 1024;

/// The longest a reply's payload is, in bytes, and how many each side has.
const maxFeedbackReplyBytes = 8 * 1024;
const maxFeedbackReplies = 50;

/// How many threads somebody elsewhere, and all of one server, start here in
/// an hour.
const maxThreadsAnHour = 30;
const maxThreadsAnHourPerServer = 200;

/// Where the files of a suggestion written here are, below [releasesPath], as
/// no domain is called so.
const suggestionsFolder = 'suggestions';

/// What each side says is in: this attachment of the object, as JSON.
const _mediaType = 'application/vnd.halkyon.feedback+json';

const _kinds = {'report', 'suggestion'};
const _statuses = {'open', 'closed', 'accepted', 'declined'};

/// How often somebody writes to authors elsewhere in an hour, replies too.
final _perPerson = DatabaseRateLimiter(
  RateLimiterConfig(
    domain: 'feedback_elsewhere',
    source: 'per_person',
    maxAttempts: 60,
    timeframe: const Duration(hours: 1),
  ),
);

String _objectId(UuidValue id) => 'feedback/${id.uuid}';

Never _refused(FeedbackRefusal reason) =>
    throw FeedbackRefusedException(reason: reason);

// What is written here.

/// The studyset of another instance known here as [publicId], with its
/// author, where [person] may write to them. Throws a [FeedbackRefusedException].
Future<({ElsewhereStudyset studyset, ReleaseAbout about, RemoteActor author})>
reachableAuthor(Session session, UuidValue person, UuidValue publicId) async {
  if (!federatesOn(session.serverpod)) {
    _refused(FeedbackRefusal.notOffered);
  }
  if (!await federates(session, person)) {
    _refused(FeedbackRefusal.notVisible);
  }
  final known = await elsewhereStudyset(session, publicId);
  if (known == null) {
    _refused(FeedbackRefusal.notFound);
  }
  final address = StudysetAddress.tryParse(known.address)!;
  final ElsewhereStudyset studyset;
  final ReleaseAbout about;
  try {
    // As its instance lists it now or some hours ago.
    studyset = await findElsewhere(session, person, address, fresh: false);
    about = await aboutOf(session, studyset);
  } on ElsewhereRefusedException catch (error) {
    _refused(switch (error.reason) {
      ElsewhereRefusal.notOffered => FeedbackRefusal.notOffered,
      ElsewhereRefusal.notReached => FeedbackRefusal.notReached,
      ElsewhereRefusal.tooOften => FeedbackRefusal.tooOften,
      _ => FeedbackRefusal.notFound,
    });
  }
  final by = ReleaseListing.read(studyset.listing).author;
  if (by.address.isEmpty) {
    _refused(FeedbackRefusal.notFound);
  }
  final RemoteActor? author;
  try {
    author = await HalkyoneFederation.of(
      session.serverpod,
    ).findActor(session.federation(), '@${by.address}');
  } on FetchException catch (error) {
    session.log('No author to write to: $error', level: LogLevel.debug);
    _refused(
      error.failure == FetchFailure.unavailable
          ? FeedbackRefusal.notReached
          : FeedbackRefusal.notFound,
    );
  }
  // Nobody but who has it published answers for it.
  if (author == null || authorityOf(author.id) != address.host) {
    _refused(FeedbackRefusal.notFound);
  }
  return (studyset: studyset, about: about, author: author);
}

/// Sends what [person] writes on the studyset of another instance known here
/// as [publicId], a thread of [kind] saying [payload], to its author; returns
/// its id here. Throws a [FeedbackRefusedException].
Future<UuidValue> writeElsewhere(
  Session session,
  UuidValue person,
  UuidValue publicId, {
  required String kind,
  required String payload,
}) async {
  if (_isLonger(payload, maxFeedbackBytes)) {
    _refused(FeedbackRefusal.tooLong);
  }
  if (!_kinds.contains(kind) || !_isThread(payload)) {
    throw ArgumentError('No report or suggestion');
  }
  final (:studyset, :about, :author) = await reachableAuthor(
    session,
    person,
    publicId,
  );
  if (kind == 'suggestion' && forbidsAdaptations(about.license)) {
    _refused(FeedbackRefusal.notFound);
  }
  await _count(session, person);
  await prepareToTell(session, person);
  final now = clock.now().toUtc();
  return await session.db.transaction((transaction) async {
    final id = const Uuid().v7obj();
    final addresses = HalkyoneFederation.of(session.serverpod).addresses;
    // INSERT INTO "elsewhere_feedback" …
    final thread = await ElsewhereFeedback.db.insertRow(
      session,
      ElsewhereFeedback(
        id: id,
        authUserId: person,
        isMine: true,
        uri: '${addresses.object(_objectId(id))}',
        publicId: studyset.publicId,
        address: studyset.address,
        title: about.title,
        remote: '${author.id}',
        host: author.id.host.toLowerCase(),
        name: nameOf(author),
        displayName: displayNameOf(author),
        kind: kind,
        payload: payload,
        createdAt: now,
        replies: '[]',
        status: 'open',
        hidden: false,
        said: 0,
        heard: 0,
        activeAt: now,
      ),
      transaction: transaction,
    );
    await _tell(session, thread, transaction);
    return id;
  });
}

/// Has [person] reply [payload] in the thread [id], which they wrote or which
/// is on a studyset of theirs. Throws a [NotFoundException] (`thread`) for any
/// other, a [FeedbackRefusedException] where it can't be sent.
Future<void> replyElsewhere(
  Session session,
  UuidValue person,
  UuidValue id,
  String payload,
) async {
  if (_isLonger(payload, maxFeedbackReplyBytes)) {
    _refused(FeedbackRefusal.tooLong);
  }
  if (_object(payload, maxFeedbackReplyBytes)?['body'] is! String) {
    throw ArgumentError('No reply');
  }
  await _act(session, person, id, (thread, now) {
    final replies = _repliesIn(thread.replies);
    if (replies.where((each) => each.fromAuthor != thread.isMine).length >=
        maxFeedbackReplies) {
      _refused(FeedbackRefusal.tooMany);
    }
    return thread.copyWith(
      replies: _json([
        ...replies,
        (
          id: const Uuid().v7(),
          fromAuthor: !thread.isMine,
          payload: payload,
          at: now,
        ),
      ]),
    );
  });
}

/// Has [person], the author, decide [decision] on the thread [id], as a
/// `FeedbackDecision` says it. Throws as [replyElsewhere] does.
Future<void> decideElsewhere(
  Session session,
  UuidValue person,
  UuidValue id,
  String decision,
) => _act(session, person, id, (thread, now) {
  if (thread.isMine) {
    throw NotFoundException(what: 'thread');
  }
  return switch (decision) {
    'closed' || 'declined' => thread.copyWith(status: decision, decidedAt: now),
    'accepted' when thread.kind == 'suggestion' => thread.copyWith(
      status: decision,
      decidedAt: now,
    ),
    'reopened' => thread.copyWith(status: 'open', decidedAt: now),
    'hidden' => thread.copyWith(hidden: true, decidedAt: now),
    'shown' => thread.copyWith(hidden: false, decidedAt: now),
    _ => throw ArgumentError.value(decision, 'decision'),
  };
});

/// Changes [person]'s thread [id] as [change] says, and tells the other side.
Future<void> _act(
  Session session,
  UuidValue person,
  UuidValue id,
  ElsewhereFeedback Function(ElsewhereFeedback thread, DateTime now) change,
) async {
  if (!federatesOn(session.serverpod)) {
    _refused(FeedbackRefusal.notOffered);
  }
  if (!await federates(session, person)) {
    _refused(FeedbackRefusal.notVisible);
  }
  await _count(session, person);
  await prepareToTell(session, person);
  await session.db.transaction((transaction) async {
    // SELECT … FROM "elsewhere_feedback"
    //   WHERE "id" = $1 AND "authUserId" = $2 FOR UPDATE
    final thread = await ElsewhereFeedback.db.findFirstRow(
      session,
      where: (t) => t.id.equals(id) & t.authUserId.equals(person),
      lockMode: LockMode.forUpdate,
      transaction: transaction,
    );
    if (thread == null || await _isBlocked(session, thread, transaction)) {
      throw NotFoundException(what: 'thread');
    }
    final now = clock.now().toUtc();
    final changed = change(
      thread,
      now,
    ).copyWith(said: thread.said + 1, activeAt: now);
    // UPDATE "elsewhere_feedback" SET … WHERE "id" = $1
    await ElsewhereFeedback.db.updateRow(
      session,
      changed,
      transaction: transaction,
    );
    await _tell(session, changed, transaction);
  });
}

Future<void> _count(Session session, UuidValue person) async {
  if (!await _perPerson.tryRecordAttempt(session, key: person.uuid)) {
    _refused(FeedbackRefusal.tooOften);
  }
}

/// Sends whoever is at the other end of [thread] what who is here said in it.
Future<void> _tell(
  Session session,
  ElsewhereFeedback thread,
  Transaction transaction,
) async {
  final server = HalkyoneFederation.of(session.serverpod);
  final sender = (await federatedPerson(
    session,
    thread.authUserId,
    transaction: transaction,
  ))!.actorId.uuid;
  final own = [
    for (final reply in _repliesIn(thread.replies))
      if (reply.fromAuthor != thread.isMine)
        {
          'id': reply.id,
          'payload': reply.payload,
          'at': reply.at.toIso8601String(),
        },
  ];
  await server.publish(
    session.federation(transaction),
    sender: sender,
    type: 'Offer',
    object: {
      'type': thread.isMine ? 'Ticket' : 'Note',
      'id': thread.isMine
          ? thread.uri
          : '${server.addresses.object(_objectId(thread.id!))}',
      'attributedTo': '${server.addresses.actor(sender)}',
      'context': '${StudysetAddress.tryParse(thread.address)!.page}',
      if (!thread.isMine) 'inReplyTo': thread.uri,
      'attachment': [
        {
          'type': 'Document',
          'mediaType': _mediaType,
          'content': jsonEncode({
            'said': thread.said,
            'replies': own,
            if (thread.isMine) ...{
              'kind': thread.kind,
              'payload': thread.payload,
            } else ...{
              'status': thread.status,
              'hidden': thread.hidden,
            },
          }),
        },
      ],
    },
    audience: Audience.only({Uri.parse(thread.remote)}),
    orderingKey: thread.uri,
  );
}

// What comes in.

/// Takes in what the other side of a thread said, which [received], an
/// `Offer`, tells: a report or a suggestion on a studyset published here, or
/// what its author did about one written here. Anything else is nobody's.
Future<void> takeFeedback(
  FederationContext context,
  ReceivedActivity received,
) async {
  final object = received.object;
  final said = object == null ? null : _saidIn(object);
  if (said == null || received.sender == null) {
    return;
  }
  await switch (object!.type) {
    'Ticket' => _takeThread(context, received, said),
    'Note' => _takeAnswer(context, received, said),
    _ => Future<void>.value(),
  };
}

Future<void> _takeThread(
  FederationContext context,
  ReceivedActivity received,
  Map<String, Object?> said,
) async {
  final (:session, :transaction) = context;
  final sender = received.sender!;
  final uri = '${received.object!.id}';
  final count = said['said'];
  final replies = _theirReplies(said['replies'], fromAuthor: false);
  if (count is! int || replies == null) {
    return;
  }
  final now = clock.now().toUtc();
  final known = await _at(session, uri, transaction);
  if (known != null) {
    if (known.isMine ||
        known.remote != '${sender.id}' ||
        count <= known.heard ||
        await _isBlocked(session, known, transaction)) {
      return;
    }
    // What it is about stands as it was first written.
    // UPDATE "elsewhere_feedback" SET … WHERE "id" = $1
    await ElsewhereFeedback.db.updateRow(
      session,
      known.copyWith(
        replies: _merged(known, replies),
        name: nameOf(sender),
        displayName: displayNameOf(sender),
        heard: count,
        activeAt: now,
        newsAt: now,
      ),
      transaction: transaction,
    );
    await noteNews(session, {known.authUserId}, transaction: transaction);
    return;
  }
  final address = StudysetAddress.tryParse(
    received.object!.text('context') ?? '',
  );
  if (address == null || address.host != hostHere(session.serverpod)) {
    return;
  }
  final (kind, payload) = switch (said) {
    {'kind': final String kind, 'payload': final String payload}
        when _kinds.contains(kind) && _isThread(payload) =>
      (kind, payload),
    _ => (null, ''),
  };
  final studyset = await publicStudysetNamed(
    session,
    address.name,
    transaction: transaction,
  );
  if (kind == null || studyset == null || studyset.isGone) {
    return;
  }
  // SELECT … FROM "studyset_release" WHERE "publishedStudysetId" = $1
  //   ORDER BY "version" DESC LIMIT 1
  final release = await StudysetRelease.db.findFirstRow(
    session,
    where: (t) => t.publishedStudysetId.equals(studyset.published.id),
    orderByList: (t) => [t.version.desc()],
    transaction: transaction,
  );
  final thread = ElsewhereFeedback(
    authUserId: studyset.published.authUserId,
    isMine: false,
    uri: uri,
    publicId: studyset.published.publicId,
    address: '$address',
    title: release?.title ?? '',
    remote: '${sender.id}',
    host: sender.id.host.toLowerCase(),
    name: nameOf(sender),
    displayName: displayNameOf(sender),
    kind: kind,
    payload: payload,
    createdAt: now,
    replies: _json(replies),
    status: 'open',
    hidden: false,
    said: 0,
    heard: count,
    activeAt: now,
    newsAt: now,
  );
  if (release == null ||
      (kind == 'suggestion' && forbidsAdaptations(release.license)) ||
      await _isBlocked(session, thread, transaction) ||
      await _isTooMuch(session, thread, transaction)) {
    return;
  }
  // INSERT INTO "elsewhere_feedback" … ON CONFLICT DO NOTHING
  await ElsewhereFeedback.db.insert(
    session,
    [thread],
    ignoreConflicts: true,
    transaction: transaction,
  );
  await noteNews(session, {thread.authUserId}, transaction: transaction);
}

Future<void> _takeAnswer(
  FederationContext context,
  ReceivedActivity received,
  Map<String, Object?> said,
) async {
  final (:session, :transaction) = context;
  final to = received.object!.uri('inReplyTo');
  final known = to == null ? null : await _at(session, '$to', transaction);
  final replies = _theirReplies(said['replies'], fromAuthor: true);
  if (known == null ||
      !known.isMine ||
      known.remote != '${received.senderId}' ||
      replies == null) {
    return;
  }
  if (said
      case {
        'said': final int count,
        'status': final String status,
        'hidden': final bool hidden,
      }
      when count > known.heard && _statuses.contains(status)) {
    final now = clock.now().toUtc();
    // UPDATE "elsewhere_feedback" SET … WHERE "id" = $1
    await ElsewhereFeedback.db.updateRow(
      session,
      known.copyWith(
        replies: _merged(known, replies),
        name: nameOf(received.sender!),
        displayName: displayNameOf(received.sender!),
        status: status,
        hidden: hidden,
        heard: count,
        activeAt: now,
        newsAt: now,
      ),
      transaction: transaction,
    );
    await noteNews(session, {known.authUserId}, transaction: transaction);
  }
}

/// Takes in that somebody elsewhere is gone, which [received], a `Delete`,
/// tells: what they wrote here goes. What was written to them stays its
/// writer's.
Future<void> takeDeletionFromFeedback(
  FederationContext context,
  ReceivedActivity received,
) async {
  if (received.objectId == received.senderId) {
    final (:session, :transaction) = context;
    // DELETE FROM "elsewhere_feedback" WHERE "remote" = $1 AND NOT "isMine"
    await ElsewhereFeedback.db.deleteWhere(
      session,
      where: (t) =>
          t.remote.equals('${received.senderId}') & t.isMine.equals(false),
      transaction: transaction,
    );
  }
}

/// Whether the author of what [thread] is on, somebody here, blocked who
/// wrote it, or the writer here whom it is to.
Future<bool> _isBlocked(
  Session session,
  ElsewhereFeedback thread,
  Transaction? transaction,
) async =>
    // SELECT count(*) FROM "federation_block"
    //   WHERE "authUserId" = $1 AND "remote" = $2
    await FederationBlock.db.count(
      session,
      where: (t) =>
          t.authUserId.equals(thread.authUserId) &
          t.remote.equals(thread.remote),
      transaction: transaction,
    ) >
    0;

/// Whether who wrote [thread], or their server, started as many as an hour
/// allows; counts one more where they didn't.
Future<bool> _isTooMuch(
  Session session,
  ElsewhereFeedback thread,
  Transaction? transaction,
) async {
  final since = thread.createdAt.subtract(const Duration(hours: 1));
  // SELECT count(*) FROM "elsewhere_feedback"
  //   WHERE "remote" = $1 AND "createdAt" > $2 AND NOT "isMine"
  return await ElsewhereFeedback.db.count(
            session,
            where: (t) =>
                t.remote.equals(thread.remote) &
                (t.createdAt > since) &
                t.isMine.equals(false),
            transaction: transaction,
          ) >=
          maxThreadsAnHour ||
      IntakeLimit.of(session.serverpod).isTooMuch(
        'feedback by server',
        domainOf(thread.host),
        anHour: maxThreadsAnHourPerServer,
      );
}

Future<ElsewhereFeedback?> _at(
  Session session,
  String uri,
  Transaction? transaction,
) =>
    // SELECT … FROM "elsewhere_feedback" WHERE "uri" = $1 FOR UPDATE
    ElsewhereFeedback.db.findFirstRow(
      session,
      where: (t) => t.uri.equals(uri),
      lockMode: transaction == null ? null : LockMode.forUpdate,
      transaction: transaction,
    );

// What people here see.

/// The threads between instances [viewer] may see, the most recently active
/// first: with [mine] all they wrote and all on their studysets, else those
/// on the studyset known here as [publicId]. What somebody elsewhere wrote on
/// one published here is for everyone here, as what somebody here writes is,
/// but for what its author hid or whom they blocked; what somebody here wrote
/// on one of another instance, for them alone.
Future<List<FeedbackView>> feedbackElsewhere(
  Session session, {
  required UuidValue viewer,
  UuidValue? publicId,
  bool mine = false,
}) async {
  if (!federatesOn(session.serverpod)) {
    return const [];
  }
  // SELECT … FROM "elsewhere_feedback"
  //   WHERE "authUserId" = $1 [or "publicId" = $1] ORDER BY "activeAt" DESC
  final threads = await ElsewhereFeedback.db.find(
    session,
    where: (t) =>
        mine ? t.authUserId.equals(viewer) : t.publicId.equals(publicId),
    orderByList: (t) => [t.activeAt.desc()],
  );
  final visible = [
    for (final thread in threads)
      if (thread.authUserId == viewer || (!thread.isMine && !thread.hidden))
        thread,
  ];
  if (visible.isEmpty) {
    return const [];
  }
  final blockedServers = await HalkyoneFederation.of(
    session.serverpod,
  ).blockedDomains(session.federation());
  // SELECT … FROM "federation_block" WHERE "authUserId" = ANY($1)
  final blocked = {
    for (final block in await FederationBlock.db.find(
      session,
      where: (t) => t.authUserId.inSet({
        for (final thread in visible) thread.authUserId,
      }),
    ))
      (block.authUserId, block.remote),
  };
  // SELECT … FROM "feedback_seen" WHERE "authUserId" = $1
  //   AND "threadId" = ANY($2)
  final seen = {
    for (final row in await FeedbackSeen.db.find(
      session,
      where: (t) =>
          t.authUserId.equals(viewer) &
          t.threadId.inSet({for (final thread in visible) thread.id!}),
    ))
      row.threadId: row.seenAt,
  };
  final people = <UuidValue, FeedbackPerson?>{};
  final views = <FeedbackView>[];
  for (final thread in visible) {
    final person = people[thread.authUserId] ??= await personHere(
      session,
      thread.authUserId,
    );
    final isBlocked =
        blocked.contains((thread.authUserId, thread.remote)) ||
        isWithin(thread.host, blockedServers);
    // One's own stays one's own.
    if (person == null || (isBlocked && !thread.isMine)) {
      continue;
    }
    final other = personElsewhere(thread.name, thread.displayName);
    final author = thread.isMine ? other : person;
    final writer = thread.isMine ? person : other;
    final isTheirs = thread.authUserId == viewer;
    final replies = _repliesIn(thread.replies);
    final lastSeen = seen[thread.id];
    views.add(
      FeedbackView(
        threadId: thread.id!,
        publicId: thread.publicId,
        studysetTitle: thread.title,
        location: thread.address,
        kind: thread.kind,
        writer: writer,
        payload: thread.payload,
        createdAt: thread.createdAt,
        messages: [
          for (final reply in replies)
            FeedbackMessageView(
              id: UuidValue.fromString(reply.id),
              by: reply.fromAuthor ? author : writer,
              fromAuthor: reply.fromAuthor,
              payload: reply.payload,
              createdAt: reply.at,
            ),
        ],
        status: thread.status,
        hidden: thread.hidden,
        mine: isTheirs && thread.isMine,
        forMe: isTheirs && !thread.isMine,
        unseen:
            isTheirs &&
            (thread.newsAt?.isAfter(lastSeen ?? DateTime.utc(0)) ?? false),
      ),
    );
  }
  return views;
}

/// The file [sha256] of the suggestion [id], which somebody elsewhere wrote on
/// a studyset of [author]'s, from their instance. Throws a
/// [NotFoundException] (`file`) for any other, and where it can't be had.
Future<ByteData> suggestedFile(
  Session session,
  UuidValue author,
  UuidValue id,
  String hash,
) async {
  Never none() => throw NotFoundException(what: 'file');
  // SELECT … FROM "elsewhere_feedback" WHERE "id" = $1
  final thread = await ElsewhereFeedback.db.findById(session, id);
  if (thread == null ||
      thread.isMine ||
      thread.authUserId != author ||
      !federatesOn(session.serverpod) ||
      !namesFile(thread.payload, hash) ||
      await _isBlocked(session, thread, null)) {
    none();
  }
  final uri = Uri.parse(thread.uri);
  final name = uri.pathSegments.lastOrNull ?? '';
  if (!_uuid.hasMatch(name)) {
    none();
  }
  try {
    final bytes = await SourceClient.of(session.serverpod).ask(
      session,
      uri.resolve('/$releasesPath/$suggestionsFolder/$name/$hash'),
    );
    if ('${sha256.convert(bytes)}' != hash) {
      none();
    }
    return ByteData.sublistView(bytes);
  } on SourceException catch (error) {
    session.log('No file of a suggestion: $error', level: LogLevel.debug);
    none();
  }
}

/// The file [hash] of the suggestion [id] written here, for the instance it
/// was sent to: whoever has its id, which nobody guesses. Null for any other,
/// one decided on, and once who wrote it isn't visible any more.
Future<Uint8List?> answerForSuggestedFile(
  Session session,
  String id,
  String hash,
) async {
  if (!federatesOn(session.serverpod) || !isSha256(hash)) {
    return null;
  }
  final UuidValue thread;
  try {
    thread = UuidValue.withValidation(id);
  } on FormatException {
    return null;
  }
  // SELECT … FROM "elsewhere_feedback" WHERE "id" = $1
  final written = await ElsewhereFeedback.db.findById(session, thread);
  if (written == null ||
      !written.isMine ||
      written.status != 'open' ||
      !namesFile(written.payload, hash) ||
      !await federates(session, written.authUserId)) {
    return null;
  }
  final path = assetPath(written.authUserId, hash);
  if (!await session.storage.fileExists(storageId: assetStorage, path: path)) {
    return null;
  }
  return Uint8List.sublistView(
    await session.storage.retrieveFile(storageId: assetStorage, path: path),
  );
}

/// Whether a suggestion's [payload] names the file [hash] among those of its
/// proposed content (`files`).
bool namesFile(String payload, String hash) =>
    switch (_object(payload, maxFeedbackBytes)?['files']) {
      final List<Object?> files => files.any(
        (file) => file is Map && file['sha256'] == hash,
      ),
      _ => false,
    };

/// Who wrote to [person] as [handle] (`emi@halkyon.li`), or whom they wrote to;
/// null for nobody.
Future<({Uri remote, String name})?> feedbackWriterNamed(
  Session session,
  UuidValue person,
  String handle,
) async {
  // SELECT … FROM "elsewhere_feedback"
  //   WHERE "authUserId" = $1 AND "name" = $2 LIMIT 1
  final known = await ElsewhereFeedback.db.findFirstRow(
    session,
    where: (t) =>
        t.authUserId.equals(person) &
        t.name.equals(handle.contains('/') ? handle : '@$handle'),
  );
  return known == null
      ? null
      : (remote: Uri.parse(known.remote), name: known.name);
}

/// The writers of the suggestions on the studyset published as [publicId] that
/// its author accepted at or after [since], each with when, as git credits
/// them.
Future<List<({DateTime at, String credit})>> creditsElsewhere(
  Session session,
  UuidValue publicId, {
  required DateTime? since,
}) async => [
  // SELECT … FROM "elsewhere_feedback" WHERE "publicId" = $1
  //   AND NOT "isMine" AND "kind" = 'suggestion' AND "status" = 'accepted'
  for (final thread in await ElsewhereFeedback.db.find(
    session,
    where: (t) =>
        t.publicId.equals(publicId) &
        t.isMine.equals(false) &
        t.kind.equals('suggestion') &
        t.status.equals('accepted'),
  ))
    if (thread.decidedAt case final at?
        when since == null || !at.isBefore(since))
      (
        at: at,
        // As they call themselves on their server, which may be anything.
        credit:
            'Co-authored-by: '
            '${(thread.displayName ?? thread.name).replaceAll(RegExp('[<>]'), ' ')} '
            '<${thread.name.startsWith('@') ? thread.name.substring(1) : thread.name}>',
      ),
];

/// Whom [person] has threads with on other servers, who are to be told that
/// they are gone.
Future<Set<Uri>> feedbackPartnersOf(
  Session session,
  UuidValue person, {
  required Transaction transaction,
}) async => {
  // The hundred last.
  // SELECT … FROM "elsewhere_feedback" WHERE "authUserId" = $1
  for (final thread in await ElsewhereFeedback.db.find(
    session,
    where: (t) => t.authUserId.equals(person),
    orderByList: (t) => [t.activeAt.desc()],
    limit: 100,
    transaction: transaction,
  ))
    Uri.parse(thread.remote),
};

/// Forgets the threads of [person], who is being deleted.
Future<void> forgetFeedbackElsewhere(
  Session session,
  UuidValue person, {
  required Transaction transaction,
}) async {
  // DELETE FROM "elsewhere_feedback" WHERE "authUserId" = $1
  await ElsewhereFeedback.db.deleteWhere(
    session,
    where: (t) => t.authUserId.equals(person),
    transaction: transaction,
  );
}

// Reading what a thread says.

typedef _Reply = ({String id, bool fromAuthor, String payload, DateTime at});

/// What [object] says for our kind to read; null for nothing.
Map<String, Object?>? _saidIn(ApObject object) {
  for (final attachment in object.objects('attachment').take(4)) {
    if (attachment.text('mediaType') == _mediaType) {
      return _object(attachment.text('content') ?? '', maxInboxBytes);
    }
  }
  return null;
}

bool _isLonger(String text, int maxBytes) =>
    text.length > maxBytes || utf8.encode(text).length > maxBytes;

/// [text] as the JSON object it is; null for anything else, and for more than
/// [maxBytes].
Map<String, Object?>? _object(String text, int maxBytes) {
  if (_isLonger(text, maxBytes)) {
    return null;
  }
  try {
    return switch (jsonDecode(text)) {
      final Map<String, Object?> json => json,
      _ => null,
    };
  } on FormatException {
    return null;
  }
}

/// Whether [payload] is a thread's: about something, by its id in a release.
bool _isThread(String payload) => switch (_object(payload, maxFeedbackBytes)) {
  {
    'target': {
      'kind': final String _,
      'item': final String _,
      'version': final int _,
    },
  } =>
    true,
  _ => false,
};

DateTime? _timeIn(Object? json) =>
    json is String ? DateTime.tryParse(json)?.toUtc() : null;

/// The other side's replies as [json] has them; null for anything else, or
/// too many. None is said to be of the future.
List<_Reply>? _theirReplies(Object? json, {required bool fromAuthor}) {
  if (json is! List || json.length > maxFeedbackReplies) {
    return null;
  }
  final now = clock.now().toUtc();
  final replies = <_Reply>[];
  for (final each in json) {
    if (each case {
      'id': final String id,
      'payload': final String payload,
      'at': final Object at,
    }) {
      final time = _timeIn(at);
      if (time == null ||
          !_uuid.hasMatch(id) ||
          _object(payload, maxFeedbackReplyBytes)?['body'] is! String) {
        return null;
      }
      replies.add((
        id: id,
        fromAuthor: fromAuthor,
        payload: payload,
        at: time.isAfter(now) ? now : time,
      ));
    } else {
      return null;
    }
  }
  return replies;
}

final _uuid = RegExp(r'^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$');

/// The replies of [thread] with the other side's as they are now, [theirs].
String _merged(ElsewhereFeedback thread, List<_Reply> theirs) => _json(
  [
    for (final reply in _repliesIn(thread.replies))
      if (reply.fromAuthor != thread.isMine) reply,
    ...theirs,
  ]..sort((a, b) => a.at.compareTo(b.at)),
);

String _json(List<_Reply> replies) => jsonEncode([
  for (final reply in replies)
    {
      'id': reply.id,
      'fromAuthor': reply.fromAuthor,
      'payload': reply.payload,
      'at': reply.at.toIso8601String(),
    },
]);

/// The replies [json] holds, as [_json] wrote them.
List<_Reply> _repliesIn(String json) => [
  for (final reply in jsonDecode(json) as List<Object?>)
    if (reply case {
      'id': final String id,
      'fromAuthor': final bool fromAuthor,
      'payload': final String payload,
      'at': final String at,
    })
      (
        id: id,
        fromAuthor: fromAuthor,
        payload: payload,
        at: DateTime.parse(at),
      ),
];
