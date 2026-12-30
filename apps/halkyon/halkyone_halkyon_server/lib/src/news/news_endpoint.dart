import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_halkyon_server/src/federation/federation_config.dart';
import 'package:halkyone_halkyon_server/src/feed/feed_read.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// Being notified of news on the caller's device (ADR 0054, D13).
class NewsEndpoint extends Endpoint {
  @override
  Set<Scope> get requiredScopes => {identified};

  /// Has the caller's device woken when there is news for them, or with [on]
  /// false no longer. The device names none but its own: the session comes
  /// from the call.
  Future<void> wake(Session session, {required bool on}) async {
    final authenticated = session.authenticated!;
    if (!Uuid.isValidUUID(fromString: authenticated.authId)) {
      return;
    }
    final sessionId = UuidValue.withValidation(authenticated.authId);
    if (on) {
      // INSERT INTO "news_device" … ON CONFLICT DO NOTHING
      await NewsDevice.db.insert(
        session,
        [
          NewsDevice(
            sessionId: sessionId,
            authUserId: authenticated.authUserId,
          ),
        ],
        ignoreConflicts: true,
      );
    } else {
      // DELETE FROM "news_device" WHERE "sessionId" = $1
      await NewsDevice.db.deleteWhere(
        session,
        where: (t) => t.sessionId.equals(sessionId),
      );
    }
  }

  /// What those the caller switched the bell on for posted since, within the
  /// last [newsLifetime], the latest first; nothing the caller wrote.
  Future<List<FeedItem>> posts(Session session) async =>
      federatesOn(session.serverpod)
      ? (await readFeed(
          session,
          session.authenticated!.authUserId,
          isNews: true,
        )).items
      : const [];
}
