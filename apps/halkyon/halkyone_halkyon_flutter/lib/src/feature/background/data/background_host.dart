import 'package:flutter/foundation.dart';

/// The icon's menu: to open the app, and to quit it.
typedef BackgroundTexts = ({String open, String quit});

/// The desktop the app may go on running on without its window (ADR 0054,
/// D13).
abstract interface class BackgroundHost() {
  /// Whether the desktop shows the app's icon. Only then does closing the
  /// window hide it; otherwise nothing would bring it back or quit the app.
  ValueListenable<bool> get hasIcon;

  /// Shows the icon with [texts], and stays from then on.
  Future<void> stay(BackgroundTexts texts);

  /// Takes the icon away; closing the window quits again.
  Future<void> leave();

  /// Brings the window to the front, hidden or not.
  Future<void> open();

  /// Whether the app starts, without its window, as the person signs in to
  /// their computer; null where it can't ask for it.
  Future<bool?> startsAtLogin();

  /// Has the app start then, or no longer; whether that was done.
  Future<bool> startAtLogin({required bool starts});
}
