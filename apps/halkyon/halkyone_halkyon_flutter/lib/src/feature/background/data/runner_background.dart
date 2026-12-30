import 'dart:async';
import 'dart:developer';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:halkyone_halkyon_flutter/src/feature/background/data/background_host.dart';

/// Windows and macOS, whose runners show the icon themselves
/// (`windows/runner/background.cpp`, `macos/Runner/MainFlutterWindow.swift`).
class RunnerBackground() implements BackgroundHost {
  this {
    // Windows' taskbar may take the icon later, or lose it.
    channel.setMethodCallHandler((call) async {
      if (call.method == 'icon') {
        _hasIcon.value = call.arguments == true;
      }
    });
  }

  /// Answered by the app's window on every desktop.
  static const channel = MethodChannel('one.halky.halkyon/background');

  final _hasIcon = ValueNotifier(false);

  @override
  ValueListenable<bool> get hasIcon => _hasIcon;

  @override
  Future<void> stay(BackgroundTexts texts) async => _hasIcon.value =
      await ask<bool>('stay', {'open': texts.open, 'quit': texts.quit}) ??
      false;

  @override
  Future<void> leave() async {
    await ask<void>('leave');
    _hasIcon.value = false;
  }

  @override
  Future<void> open() => ask<void>('open');

  @override
  Future<bool?> startsAtLogin() => ask<bool>('startsAtLogin');

  @override
  Future<bool> startAtLogin({required bool starts}) async =>
      await ask<bool>('startAtLogin', starts) ?? false;

  /// Asks the window's runner; null where it fails or doesn't know.
  static Future<T?> ask<T>(String method, [Object? arguments]) async {
    try {
      return await channel.invokeMethod<T>(method, arguments);
    } on PlatformException catch (error) {
      log('The window did not $method: $error', name: 'halkyon.background');
    } on MissingPluginException {
      log('The window knows no $method', name: 'halkyon.background');
    }
    return null;
  }
}
