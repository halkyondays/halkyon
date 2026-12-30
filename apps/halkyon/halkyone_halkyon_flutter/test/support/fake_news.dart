import 'dart:async';

import 'package:halkyone_halkyon_flutter/src/feature/feed/model/feed.dart';
import 'package:halkyone_halkyon_flutter/src/feature/news/data/news_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/news/data/system_notifications.dart';
import 'package:halkyone_halkyon_flutter/src/feature/news/model/news.dart';

/// [SystemNotifications] in memory: allowed as [allowed] says, once asked
/// for as [allowsOnceAsked] does.
class FakeSystemNotifications({
  var bool allowed = true,
  var bool allowsOnceAsked = true,
}) implements SystemNotifications {
  /// What shows now, by its ID, and how often anything was shown.
  final showing = <int, News>{};
  int shown = 0;
  int settingsOpened = 0;
  String? person;
  final tapped = StreamController<NewsTap>.broadcast();

  List<String> get titles => [for (final news in showing.values) news.title];

  @override
  Future<void> show(
    News news, {
    required String person,
    required String channel,
  }) async {
    showing[news.id] = news;
    this.person = person;
    shown++;
  }

  @override
  Future<void> cancel(int id) async => showing.remove(id);

  @override
  Stream<NewsTap> get taps => tapped.stream;

  @override
  Future<bool> isAllowed() async => allowed;

  @override
  Future<bool> ask() async => allowed = allowsOnceAsked;

  @override
  Future<void> openSettings() async => settingsOpened++;
}

/// [NewsGateway] in memory.
class FakeNewsGateway() implements NewsGateway {
  bool isDown = false;

  /// Whether the device is to be woken; null while never told.
  bool? isWoken;
  int asked = 0;
  List<FeedItem> items = [];

  void _reach() {
    if (isDown) {
      throw Exception('The instance does not answer.');
    }
  }

  @override
  Future<void> wake({required bool isOn}) async {
    _reach();
    isWoken = isOn;
  }

  @override
  Future<List<FeedItem>> posts() async {
    asked++;
    _reach();
    return items;
  }
}
