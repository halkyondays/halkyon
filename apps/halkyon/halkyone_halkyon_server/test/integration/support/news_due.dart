import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';

import '../test_tools/serverpod_test_tools.dart';
import 'auth_fixtures.dart';

/// Signs [person] in on a new device, on which they want to be notified;
/// returns its session.
Future<UuidValue> signInNotified(
  Session session,
  TestSessionBuilder sessionBuilder,
  TestEndpoints endpoints,
  UuidValue person,
) async {
  final device = await signInNewDevice(session, person, scopes: {identified});
  await endpoints.news.wake(
    sessionBuilder.copyWith(
      authentication: AuthenticationOverride.authenticationInfo(
        person.uuid,
        {identified},
        authId: device.uuid,
      ),
    ),
    on: true,
  );
  return device;
}

/// Whom there is news for since this was last asked.
Future<Set<UuidValue>> newsDue(Session session) async => {
  // DELETE FROM "news_due" RETURNING …
  for (final due in await NewsDue.db.deleteWhere(
    session,
    where: (t) => t.id.notEquals(null),
  ))
    due.authUserId,
};
