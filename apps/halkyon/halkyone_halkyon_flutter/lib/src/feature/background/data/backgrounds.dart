import 'dart:async';
import 'dart:developer';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dbus/dbus.dart';
import 'package:flutter/services.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_halkyon_flutter/src/core/desktop/status_notifier_item.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/data/device_settings_store.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/device_texts.dart';
import 'package:halkyone_halkyon_flutter/src/feature/background/data/background_host.dart';
import 'package:halkyone_halkyon_flutter/src/feature/background/data/background_switch.dart';
import 'package:halkyone_halkyon_flutter/src/feature/background/data/linux_background.dart';
import 'package:halkyone_halkyon_flutter/src/feature/background/data/login_start.dart';
import 'package:halkyone_halkyon_flutter/src/feature/background/data/runner_background.dart';
import 'package:halkyone_halkyon_flutter/src/feature/background/data/running_app.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

RunningApp _runningApp(String support) =>
    RunningApp(p.join(support, 'window.sock'));

/// Ends this Halkyon if one is running in the background already, which
/// shows its window instead. On Linux; Windows' runner does so before Dart
/// runs, and macOS starts no second one.
Future<void> yieldToRunning() async {
  if (Platform.isLinux) {
    final support = (await getApplicationSupportDirectory()).path;
    if (await _runningApp(support).show()) {
      exit(0);
    }
  }
}

/// Whether the app goes on running without its window, kept in [document];
/// null but on a desktop. [support] is the app's folder, and [settings] say
/// in which language the icon's menu is.
Future<BackgroundSwitch?> openBackground(
  StoredDocument document, {
  required String support,
  required DeviceSettingsStore settings,
  required bool startedHidden,
}) async {
  final host = switch (Platform.operatingSystem) {
    'windows' || 'macos' => RunnerBackground(),
    'linux' => await _linux(support),
    _ => null,
  };
  return host == null
      ? null
      : await BackgroundSwitch.open(
          document,
          host: host,
          texts: () async {
            final l10n = await deviceTexts(settings);
            return (open: l10n.backgroundOpen, quit: l10n.backgroundQuit);
          },
          startedHidden: startedHidden,
        );
}

/// Null where the icon can't be drawn or the desktop has no bus: the app
/// starts all the same, without this.
Future<BackgroundHost?> _linux(String support) async {
  try {
    return LinuxBackground(
      bus: DBusClient.session(),
      icons: await _appIcons(),
      running: _runningApp(support),
      login: LoginStart.of(
        Platform.environment,
        executable: Platform.resolvedExecutable,
      ),
      // As closing the window does.
      quit: () => unawaited(
        ServicesBinding.instance.exitApplication(ui.AppExitType.required),
      ),
    );
  } on Object catch (error) {
    log('No running in the background: $error', name: 'halkyon.background');
    return null;
  }
}

/// The app's icon, for a top bar: sent as pixels, since a snap's files are out
/// of the shell's reach.
Future<List<IndicatorIcon>> _appIcons() async {
  final file = await rootBundle.load('assets/icon/halkyon_icon.png');
  return [
    for (final size in [24, 48])
      (size: size, argb: await _argb(file.buffer.asUint8List(), size)),
  ];
}

Future<Uint8List> _argb(Uint8List png, int size) async {
  final codec = await ui.instantiateImageCodec(
    png,
    targetWidth: size,
    targetHeight: size,
  );
  final image = (await codec.getNextFrame()).image;
  final rgba = (await image.toByteData(
    format: ui.ImageByteFormat.rawStraightRgba,
  ))!.buffer.asUint8List();
  image.dispose();
  codec.dispose();
  return Uint8List.fromList([
    for (var at = 0; at < rgba.length; at += 4) ...[
      rgba[at + 3],
      rgba[at],
      rgba[at + 1],
      rgba[at + 2],
    ],
  ]);
}
