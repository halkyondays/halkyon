import 'dart:async';
import 'dart:developer';

import 'package:dbus/dbus.dart';
import 'package:flutter/foundation.dart';
import 'package:halkyone_halkyon_flutter/src/core/desktop/status_notifier_item.dart';
import 'package:halkyone_halkyon_flutter/src/feature/background/data/background_host.dart';
import 'package:halkyone_halkyon_flutter/src/feature/background/data/login_start.dart';
import 'package:halkyone_halkyon_flutter/src/feature/background/data/runner_background.dart';
import 'package:halkyone_halkyon_flutter/src/feature/background/data/running_app.dart';

/// A Linux desktop: the icon through a StatusNotifierItem, on a connection of
/// its own beside the Pomodoro timer's, as each has one menu; its window
/// hidden by the runner (`linux/runner/my_application.cc`).
class LinuxBackground({
  required final DBusClient _bus,
  required final List<IndicatorIcon> _icons,

  /// Where a second one started finds this one.
  required final RunningApp _running,

  /// Starts it at login; null where no folder for that is known.
  required final LoginStart? _login,

  /// Quits the app.
  required final void Function() _quit,
}) implements BackgroundHost {
  late final _item = StatusNotifierItem(
    _bus,
    id: 'halkyon_background',
    icons: _icons,
  );
  StreamSubscription<String>? _chosen;
  StreamSubscription<bool>? _shown;
  final _hasIcon = ValueNotifier(false);

  @override
  ValueListenable<bool> get hasIcon => _hasIcon;

  @override
  Future<void> stay(BackgroundTexts texts) async {
    _chosen ??= _item.chosen.listen(
      (key) => key == 'open' ? unawaited(open()) : _quit(),
    );
    // Top bars come and go: GNOME's with its extension, all with the shell.
    _shown ??= _item.shown.listen((shown) => unawaited(_tell(shown)));
    var shown = false;
    try {
      shown = await _item.show(
        title: 'Halkyon',
        label: '',
        entries: [
          (key: 'open', label: texts.open, enabled: true),
          (key: 'quit', label: texts.quit, enabled: true),
        ],
      );
    } on Exception catch (error) {
      log('No icon in the top bar: $error', name: 'halkyon.background');
    }
    await _tell(shown);
    await _running.listen(open);
  }

  Future<void> _tell(bool shown) async {
    await RunnerBackground.ask<void>('stays', shown);
    _hasIcon.value = shown;
  }

  @override
  Future<void> leave() async {
    await _shown?.cancel();
    _shown = null;
    await _tell(false);
    await _running.close();
    try {
      await _item.hide();
    } on Exception catch (error) {
      log('The icon stays: $error', name: 'halkyon.background');
    }
  }

  @override
  Future<void> open() => RunnerBackground.ask<void>('open');

  @override
  Future<bool?> startsAtLogin() async => _login?.isOn;

  @override
  Future<bool> startAtLogin({required bool starts}) =>
      _login?.switchTo(isOn: starts) ?? Future.value(false);
}
