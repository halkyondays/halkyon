import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'package:flutter/widgets.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_halkyon_flutter/src/feature/news/data/system_notifications.dart';

/// Whether the person wants to be notified of news on this device (ADR 0054,
/// D13): off at first, kept in [_document] for the device alone, whoever is
/// signed in.
class NewsSwitch({
  /// The device's notifications.
  required final SystemNotifications system,
  required final StoredDocument _document,
}) extends ChangeNotifier {
  var _isOn = false;
  var _isAllowed = true;
  AppLifecycleListener? _lifecycle;

  /// Opens the switch [document] holds, off at first; whether the system
  /// allows notifications is asked again as the app comes back.
  static Future<NewsSwitch> open(
    StoredDocument document, {
    required SystemNotifications system,
  }) async {
    final news = NewsSwitch(system: system, document: document);
    try {
      if (await document.read() case final text?) {
        if (jsonDecode(text) case {'on': final bool isOn}) {
          news._isOn = isOn;
        }
      }
    } on Object catch (error) {
      log('Whether to notify not read: $error', name: 'halkyon.news');
    }
    if (news._isOn) {
      news._isAllowed = await system.isAllowed();
    }
    news._lifecycle = AppLifecycleListener(
      onResume: () => unawaited(news.refresh()),
    );
    return news;
  }

  /// Whether the person wants it.
  bool get isOn => _isOn;

  /// Whether the system lets the app notify; true until it is wanted.
  bool get isAllowed => _isAllowed;

  /// Asks the system anew whether the app may notify.
  Future<void> refresh() async {
    if (_isOn) {
      _isAllowed = await system.isAllowed();
      notifyListeners();
    }
  }

  /// Switches it on, asking the system to allow it, or off.
  Future<void> switchTo({required bool isOn}) async {
    _isOn = isOn;
    _isAllowed = true;
    notifyListeners();
    if (isOn) {
      _isAllowed = await system.isAllowed() || await system.ask();
      notifyListeners();
    }
    try {
      await _document.write(jsonEncode({'on': isOn}));
    } on Object catch (error) {
      log('Whether to notify not kept: $error', name: 'halkyon.news');
    }
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    super.dispose();
  }
}
