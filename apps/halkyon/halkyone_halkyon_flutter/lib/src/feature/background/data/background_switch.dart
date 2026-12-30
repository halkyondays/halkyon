import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'package:flutter/widgets.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_halkyon_flutter/src/feature/background/data/background_host.dart';

/// Whether the app goes on running once its window is closed (ADR 0054, D13),
/// so that it still syncs and notifies: off at first, kept in [_document] for
/// the computer alone.
class BackgroundSwitch({
  required final BackgroundHost host,
  required final StoredDocument _document,

  /// The icon's menu, in the language in use.
  required final Future<BackgroundTexts> Function() _texts,
}) extends ChangeNotifier {
  /// How long an app started without its window waits for its icon: as the
  /// person signs in, the desktop's bar may come after it.
  static const patience = Duration(minutes: 1);

  var _isOn = false;
  bool? _startsAtLogin;
  BackgroundTexts? _shown;
  AppLifecycleListener? _lifecycle;
  Timer? _waiting;

  /// Opens the switch [document] holds, off at first, and stays if it is on.
  /// An app [startedHidden] shows its window after all where no icon would
  /// open it.
  static Future<BackgroundSwitch> open(
    StoredDocument document, {
    required BackgroundHost host,
    required Future<BackgroundTexts> Function() texts,
    bool startedHidden = false,
  }) async {
    final background = BackgroundSwitch(
      host: host,
      document: document,
      texts: texts,
    );
    host.hasIcon.addListener(background.notifyListeners);
    try {
      if (await document.read() case final text?) {
        if (jsonDecode(text) case {'on': final bool isOn}) {
          background._isOn = isOn;
        }
      }
    } on Object catch (error) {
      log('Whether to stay not read: $error', name: 'halkyon.background');
    }
    background._startsAtLogin = await host.startsAtLogin();
    if (background._isOn) {
      await background._stay();
    }
    if (startedHidden && !host.hasIcon.value) {
      if (background._isOn) {
        background._waiting = Timer(patience, () {
          if (!host.hasIcon.value) {
            unawaited(host.open());
          }
        });
      } else {
        await host.open();
      }
    }
    // The menu follows the language, at the latest as the window goes.
    background._lifecycle = AppLifecycleListener(
      onHide: () {
        if (background._isOn) {
          unawaited(background._stay());
        }
      },
    );
    return background;
  }

  /// Whether the person wants it.
  bool get isOn => _isOn;

  /// Whether the desktop shows the icon, without which closing quits.
  bool get hasIcon => host.hasIcon.value;

  /// Whether the app starts as the person signs in to their computer; null
  /// where it can't.
  bool? get startsAtLogin => _startsAtLogin;

  Future<void> _stay() async {
    final texts = await _texts();
    if (_isOn && (texts != _shown || !hasIcon)) {
      _shown = texts;
      await host.stay(texts);
    }
  }

  /// Switches it on or off; off, the app doesn't start by itself either.
  Future<void> switchTo({required bool isOn}) async {
    _isOn = isOn;
    notifyListeners();
    if (isOn) {
      await _stay();
    } else {
      _waiting?.cancel();
      _shown = null;
      await host.leave();
      if (_startsAtLogin ?? false) {
        await startAtLogin(starts: false);
      }
    }
    notifyListeners();
    try {
      await _document.write(jsonEncode({'on': isOn}));
    } on Object catch (error) {
      log('Whether to stay not kept: $error', name: 'halkyon.background');
    }
  }

  /// Has the app start as the person signs in to their computer, or no longer.
  Future<void> startAtLogin({required bool starts}) async {
    await host.startAtLogin(starts: starts);
    // What the system says, as it may have refused.
    _startsAtLogin = await host.startsAtLogin();
    notifyListeners();
  }

  @override
  void dispose() {
    _waiting?.cancel();
    _lifecycle?.dispose();
    host.hasIcon.removeListener(notifyListeners);
    super.dispose();
  }
}
