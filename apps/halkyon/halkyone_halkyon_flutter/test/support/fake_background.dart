import 'package:flutter/foundation.dart';
import 'package:halkyone_halkyon_flutter/src/feature/background/data/background_host.dart';

/// A desktop in memory, which shows icons while [showsIcons].
class FakeBackgroundHost({
  var bool showsIcons = true,

  /// Null for one the app can't ask to start it.
  var bool? startsApp = false,

  /// Whether it does as asked at sign-in.
  final bool allowsLogin = true,
}) implements BackgroundHost {
  @override
  final ValueNotifier<bool> hasIcon = ValueNotifier(false);

  /// The menu shown; null while none is.
  BackgroundTexts? menu;

  /// How often it was told to stay, and to show the window.
  int stayed = 0;
  int opened = 0;

  @override
  Future<void> stay(BackgroundTexts texts) async {
    stayed++;
    menu = texts;
    hasIcon.value = showsIcons;
  }

  @override
  Future<void> leave() async {
    menu = null;
    hasIcon.value = false;
  }

  @override
  Future<void> open() async => opened++;

  @override
  Future<bool?> startsAtLogin() async => startsApp;

  @override
  Future<bool> startAtLogin({required bool starts}) async {
    if (allowsLogin) {
      startsApp = starts;
    }
    return allowsLogin;
  }
}
