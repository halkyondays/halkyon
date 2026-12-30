import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:halkyone_halkyon_flutter/src/feature/news/data/system_notifications.dart';
import 'package:halkyone_halkyon_flutter/src/feature/news/model/news.dart';

/// [SystemNotifications] through `flutter_local_notifications`.
class LocalNotifications(final FlutterLocalNotificationsPlugin _plugin)
    implements SystemNotifications {
  final _taps = StreamController<NewsTap>.broadcast();

  /// The one that started the app, until someone listens.
  NewsTap? _launched;

  /// The system's notifications; null where they don't start (a desktop
  /// without a notification service, say).
  static Future<LocalNotifications?> forDevice() async {
    try {
      final plugin = FlutterLocalNotificationsPlugin();
      final notifications = LocalNotifications(plugin);
      // Asked for as the person switches notifications on, not at start.
      const darwin = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      await plugin.initialize(
        onDidReceiveNotificationResponse: (response) {
          if (tapOf(response.payload) case final tap?) {
            notifications._taps.add(tap);
          }
        },
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@drawable/ic_stat_news'),
          iOS: darwin,
          macOS: darwin,
          linux: LinuxInitializationSettings(defaultActionName: 'Open'),
          windows: WindowsInitializationSettings(
            appName: 'Halkyon',
            appUserModelId: 'HalkyonDays.Halkyon',
            // Fixed for good: Windows knows the app's notifications by it.
            guid: '5a0d6d1e-6b0f-4f7e-9d0c-2f1f0b7c4e93',
          ),
        ),
      );
      // The plugin throws where it can't tell: on Linux, where a notification
      // starts no app.
      final launch = defaultTargetPlatform == TargetPlatform.linux
          ? null
          : await plugin.getNotificationAppLaunchDetails();
      if (launch != null && launch.didNotificationLaunchApp) {
        notifications._launched = tapOf(launch.notificationResponse?.payload);
      }
      return notifications;
    } on Object catch (error) {
      log('No notifications on this device: $error', name: 'halkyon.news');
      return null;
    }
  }

  /// What a notification carries: whose it is, and where it leads.
  static String payloadOf(NewsTap tap) =>
      jsonEncode({'person': tap.person, 'path': tap.path});

  /// What [payload] says; null for one that isn't of news.
  static NewsTap? tapOf(String? payload) {
    try {
      if (jsonDecode(payload ?? '')
          case {
            'person': final String person,
            'path': final String path,
          }
          when path.startsWith('/')) {
        return (person: person, path: path);
      }
    } on FormatException {
      // Not one of these.
    }
    return null;
  }

  @override
  Stream<NewsTap> get taps => Stream.multi((listener) {
    if (_launched case final tap?) {
      _launched = null;
      listener.add(tap);
    }
    final taps = _taps.stream.listen(listener.add);
    listener.onCancel = taps.cancel;
  });

  @override
  Future<void> show(
    News news, {
    required String person,
    required String channel,
  }) => _plugin.show(
    id: news.id,
    title: news.title,
    body: news.body,
    notificationDetails: NotificationDetails(
      android: AndroidNotificationDetails(
        'news',
        channel,
        category: AndroidNotificationCategory.social,
        // Not on a locked screen that hides what is private.
        visibility: NotificationVisibility.private,
        styleInformation: BigTextStyleInformation(news.body),
      ),
      linux: const LinuxNotificationDetails(),
    ),
    payload: payloadOf((person: person, path: news.path)),
  );

  // On Windows it does nothing but for an app installed as a package (MSIX):
  // the notification stays in the action centre until it is cleared.
  @override
  Future<void> cancel(int id) => _plugin.cancel(id: id);

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  MacOSFlutterLocalNotificationsPlugin? get _macOS => _plugin
      .resolvePlatformSpecificImplementation<
        MacOSFlutterLocalNotificationsPlugin
      >();

  @override
  Future<bool> isAllowed() async {
    try {
      return switch (defaultTargetPlatform) {
        TargetPlatform.android =>
          await _android?.areNotificationsEnabled() ?? false,
        TargetPlatform.macOS =>
          (await _macOS?.checkPermissions())?.isEnabled ?? false,
        // Linux and Windows ask nothing of an app before it notifies.
        _ => true,
      };
    } on Object catch (error) {
      log('Whether to notify is not known: $error', name: 'halkyon.news');
      return true;
    }
  }

  @override
  Future<bool> ask() async {
    try {
      return switch (defaultTargetPlatform) {
        TargetPlatform.android =>
          await _android?.requestNotificationsPermission() ?? false,
        TargetPlatform.macOS =>
          await _macOS?.requestPermissions(alert: true, sound: true) ?? false,
        _ => true,
      };
    } on Object catch (error) {
      log('Notifications not allowed: $error', name: 'halkyon.news');
      return false;
    }
  }

  @override
  Future<void> openSettings() async {
    try {
      await switch (defaultTargetPlatform) {
        TargetPlatform.android => _android?.openAppNotificationSettings(),
        TargetPlatform.macOS => _macOS?.openAppNotificationSettings(),
        _ => null,
      };
    } on Object catch (error) {
      log('Notification settings not opened: $error', name: 'halkyon.news');
    }
  }
}
