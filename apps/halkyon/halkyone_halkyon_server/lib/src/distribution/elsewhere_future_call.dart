import 'package:clock/clock.dart';
import 'package:halkyone_halkyon_server/src/distribution/elsewhere.dart';
import 'package:serverpod/serverpod.dart';

/// Deletes what is kept of other instances' releases once nobody needed it
/// for a while ([pruneElsewhere]); the server schedules it daily when it
/// starts (`server.dart`).
class ElsewhereFutureCall extends FutureCall {
  /// Prunes, and logs how many releases went.
  Future<void> pruneReleases(Session session) async {
    final pruned = await pruneElsewhere(session, now: clock.now());
    session.log("Deleted the files of $pruned releases of others' studysets.");
  }
}
