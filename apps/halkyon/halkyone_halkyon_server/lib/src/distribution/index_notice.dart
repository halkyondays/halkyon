import 'dart:async';

import 'package:halkyone_halkyon_distribution/halkyone_halkyon_distribution.dart';
import 'package:halkyone_halkyon_server/src/distribution/release_serving.dart';
import 'package:halkyone_halkyon_server/src/distribution/studyset_sources.dart';
import 'package:halkyone_halkyon_server/src/federation/federation_config.dart';
import 'package:halkyone_halkyon_server/src/federation/public_studysets.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';

/// Has the indexes this instance works with (`STUDYSET_SOURCES`,
/// `STUDYSET_SUMS`) look at [published] anew, in the background: a release of
/// it is out, or it was withdrawn. Only where its author is visible in the
/// fediverse, as an index is given nothing else ([answerForRelease]).
/// Returns when they were told, for tests: whoever publishes doesn't wait.
Future<void> noticeIndexes(
  Session session,
  PublishedStudyset published,
) async {
  final pod = session.serverpod;
  if (StudysetSources.of(pod).indexes.isEmpty ||
      !federatesOn(pod) ||
      !await federates(session, published.authUserId)) {
    return;
  }
  // SELECT … FROM "published_part"
  //   WHERE "authUserId" = $1 AND "studysetId" = $2
  final part = await PublishedPart.db.findFirstRow(
    session,
    where: (t) =>
        t.authUserId.equals(published.authUserId) &
        t.studysetId.equals(published.studysetId),
  );
  if (part == null) {
    return;
  }
  final address = StudysetAddress(hostHere(pod), part.name);
  // A session of its own: the request's ends with its answer.
  await pod.withSession(
    (session) => SourceClient.of(pod).tellIndexes(session, address),
  );
}
