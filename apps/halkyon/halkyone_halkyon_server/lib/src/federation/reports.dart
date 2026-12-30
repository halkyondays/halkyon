import 'package:clock/clock.dart';
import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_federation_server/federation.dart';
import 'package:halkyone_halkyon_server/src/discussion/discussion_rules.dart';
import 'package:halkyone_halkyon_server/src/federation/federation_config.dart';
import 'package:halkyone_halkyon_server/src/federation/intake_limit.dart';
import 'package:halkyone_halkyon_server/src/federation/public_studysets.dart';
import 'package:halkyone_halkyon_server/src/federation/public_threads.dart';
import 'package:halkyone_halkyon_server/src/federation/release_notes.dart';
import 'package:halkyone_halkyon_server/src/federation/rich_html.dart';
import 'package:halkyone_halkyon_server/src/feed/replies.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';

// What other servers report of people here and their studysets (`Flag`), for
// the instance's operators alone (ADR 0050). Nobody reported is told.

/// How many reports of one server, and all others of its domain, wait at
/// once: beyond them it isn't heard, so that none fills the operators' list.
const maxReportsPerServer = 100;

/// How many reports are listed at once.
const reportsPageSize = 50;

const _maxText = 2000;
const _maxStudysets = 20;

/// Keeps what [received], a `Flag`, reports, a report for each person it
/// names; nothing for what isn't here.
Future<void> takeReport(
  FederationContext context,
  ReceivedActivity received,
) async {
  final (:session, :transaction) = context;
  final report = HalkyoneFederation.of(session.serverpod).reportOf(received);
  if (report == null) {
    return;
  }
  final host = received.senderId.host.toLowerCase();
  final studysets = <UuidValue, List<UuidValue>>{};
  final releases = <UuidValue, List<String>>{};
  for (final actor in report.actors.take(_maxStudysets)) {
    final id = _uuid(actor);
    if (id == null) {
      continue;
    }
    // SELECT … FROM "federated_person" WHERE "actorId" = $1
    final person = await FederatedPerson.db.findFirstRow(
      session,
      where: (t) => t.actorId.equals(id),
      transaction: transaction,
    );
    if (person != null) {
      studysets[person.authUserId] ??= [];
      continue;
    }
    // SELECT … FROM "published_part" WHERE "actorId" = $1
    final part = await PublishedPart.db.findFirstRow(
      session,
      where: (t) => t.actorId.equals(id),
      transaction: transaction,
    );
    if (part != null) {
      (studysets[part.authUserId] ??= []).add(id);
    }
  }
  for (final object in report.objects.take(_maxStudysets)) {
    if (discussionPostIn(object) case final id?) {
      // SELECT … FROM "discussion_post" WHERE "id" = $1
      final post = await DiscussionPost.db.findById(
        session,
        id,
        transaction: transaction,
      );
      if (post?.authUserId case final writer?) {
        (releases[writer] ??= []).add(discussionObjectId(id));
      }
      continue;
    }
    if (replyIn(object) case final id?) {
      // SELECT … FROM "fediverse_reply" WHERE "id" = $1
      final reply = await FediverseReply.db.findById(
        session,
        id,
        transaction: transaction,
      );
      if (reply != null) {
        (releases[reply.authUserId] ??= []).add(replyObjectId(id));
      }
      continue;
    }
    if (object.split('/') case ['releases', final publicId, final number]) {
      final id = _uuid(publicId);
      final version = int.tryParse(number);
      final published = id == null || version == null
          ? null
          // SELECT … FROM "published_studyset" WHERE "publicId" = $1
          : await PublishedStudyset.db.findFirstRow(
              session,
              where: (t) => t.publicId.equals(id),
              transaction: transaction,
            );
      if (published != null) {
        (releases[published.authUserId] ??= []).add(
          releaseNoteId(published.publicId, version!),
        );
      }
    }
  }
  final domain = domainOf(host);
  // SELECT count(*) FROM "federation_report"
  //   WHERE "host" = $1 OR "host" LIKE '%.' || $1
  var waiting = await FederationReport.db.count(
    session,
    where: (t) => t.host.equals(domain) | t.host.like('%.$domain'),
    transaction: transaction,
  );
  for (final person in {...studysets.keys, ...releases.keys}) {
    if (waiting++ >= maxReportsPerServer) {
      return;
    }
    await FederationReport.db.insertRow(
      session,
      FederationReport(
        receivedAt: clock.now().toUtc(),
        host: host,
        text: String.fromCharCodes(report.text.runes.take(_maxText)),
        authUserId: person,
        studysets: studysets[person] ?? const [],
        releases: releases[person] ?? const [],
      ),
      transaction: transaction,
    );
  }
}

UuidValue? _uuid(String text) {
  try {
    return UuidValue.withValidation(text);
  } on FormatException {
    return null;
  }
}

/// The reports that wait, the longest waiting first, [reportsPageSize] from
/// [offset] on.
Future<List<FederationReportView>> waitingReports(
  Session session, {
  required int offset,
}) async {
  // SELECT … FROM "federation_report" ORDER BY "id" LIMIT 50 OFFSET $1
  final reports = await FederationReport.db.find(
    session,
    orderBy: (t) => t.id,
    limit: reportsPageSize,
    offset: offset < 0 ? 0 : offset,
  );
  final people = await profilesOf(session, {
    for (final report in reports) report.authUserId,
  });
  return [
    for (final report in reports)
      FederationReportView(
        id: report.id!,
        receivedAt: report.receivedAt,
        host: report.host,
        text: report.text,
        account: report.authUserId,
        handle: people[report.authUserId]?.handle,
        about: [
          for (final actor in report.studysets)
            // SELECT … FROM "published_part" WHERE "actorId" = $1
            ?await _reported(session, (t) => t.actorId.equals(actor)),
          for (final release in report.releases)
            ?switch ((discussionPostIn(release), replyIn(release))) {
              (final post?, _) => await _reportedPost(session, post),
              (_, final reply?) => await _reportedReply(session, reply),
              _ => await _reportedRelease(session, release),
            },
        ],
      ),
  ];
}

Future<ReportedStudyset?> _reportedPost(Session session, UuidValue id) async {
  // SELECT … FROM "discussion_post" WHERE "id" = $1
  final post = await DiscussionPost.db.findById(session, id);
  final question = post?.questionId == null
      ? post
      : await DiscussionPost.db.findById(session, post!.questionId!);
  if (post == null || post.deletedAt != null || question == null) {
    return null;
  }
  final thread = await PublicThread.of(session, question);
  final isPublic = thread != null && await thread.find(post) != null;
  final text = switch (post.kind) {
    'question' => post.title ?? '',
    'answer' => plainDescription(post.body),
    _ => post.body,
  };
  return ReportedStudyset(
    title: titleFrom(text, maxTitleLength),
    pageUrl: isPublic
        ? '${questionPageUrl(HalkyoneFederation.of(session.serverpod).addresses.origin, thread.studyset.part.name, question.id!)}'
        : null,
  );
}

/// The whole of a reply to another server's post, as operators see it
/// nowhere else.
Future<ReportedStudyset?> _reportedReply(Session session, UuidValue id) async {
  // SELECT … FROM "fediverse_reply" WHERE "id" = $1
  final reply = await FediverseReply.db.findById(session, id);
  return reply == null ? null : ReportedStudyset(title: reply.body);
}

Future<ReportedStudyset?> _reportedRelease(
  Session session,
  String release,
) async {
  final [_, publicId, version] = release.split('/');
  // SELECT … FROM "published_studyset" WHERE "publicId" = $1
  final published = await PublishedStudyset.db.findFirstRow(
    session,
    where: (t) => t.publicId.equals(UuidValue.fromString(publicId)),
  );
  return published == null
      ? null
      // SELECT … FROM "published_part"
      //   WHERE "authUserId" = $1 AND "studysetId" = $2
      : await _reported(
          session,
          (t) =>
              t.authUserId.equals(published.authUserId) &
              t.studysetId.equals(published.studysetId),
          version: int.parse(version),
        );
}

Future<ReportedStudyset?> _reported(
  Session session,
  WhereExpressionBuilder<PublishedPartTable> where, {
  int? version,
}) async {
  final part = await PublishedPart.db.findFirstRow(session, where: where);
  if (part == null) {
    return null;
  }
  final isPublic = await publicStudysetOf(session, part.actorId) != null;
  return ReportedStudyset(
    title: part.title,
    version: version,
    pageUrl: isPublic
        ? '${studysetPageUrl(HalkyoneFederation.of(session.serverpod).addresses.origin, part.name)}'
        : null,
  );
}
