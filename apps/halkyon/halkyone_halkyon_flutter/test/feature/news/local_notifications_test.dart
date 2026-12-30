import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/news/data/local_notifications.dart';

/// Linux's part of the plugin, on no bus. As the real one, it throws where it
/// is asked what started the app.
class _Linux()
    extends FlutterLocalNotificationsPlatform
    implements LinuxFlutterLocalNotificationsPlugin {
  @override
  Future<bool?> initialize({
    required LinuxInitializationSettings settings,
    DidReceiveNotificationResponseCallback? onDidReceiveNotificationResponse,
  }) async => true;

  @override
  Future<void> show({
    required int id,
    String? title,
    String? body,
    LinuxNotificationDetails? notificationDetails,
    String? payload,
  }) async {}

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('Linux has notifications', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    FlutterLocalNotificationsPlatform.instance = _Linux();
    expect(await LocalNotifications.forDevice(), isNotNull);
  });
}
