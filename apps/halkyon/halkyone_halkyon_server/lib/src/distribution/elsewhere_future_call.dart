import 'package:clock/clock.dart';
import 'package:halkyone_halkyon_server/src/distribution/elsewhere.dart';
import 'package:serverpod/serverpod.dart';

/// Deletes what is kept of other instances' releases once nobody needed it
/// for a while ([pruneElsewhere]); the server schedules it daily when it
/// starts (`server.dart`), and before that asks the index the operator trusts
/// for the hashes it hasn't vouched for yet ([checkSums]).
class ElsewhereFutureCall extends FutureCall {
  /// Checks, then prunes, and logs how many releases went.
  Future<void> pruneReleases(Session session) async {
    await checkSums(session, now: clock.now());
    final pruned = await pruneElsewhere(session, now: clock.now());
    session.log("Deleted the files of $pruned releases of others' studysets.");
  }
}
