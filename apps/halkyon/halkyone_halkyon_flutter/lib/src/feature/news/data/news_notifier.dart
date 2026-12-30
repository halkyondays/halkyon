import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/news/data/news_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/news/data/news_reader.dart';
import 'package:halkyone_halkyon_flutter/src/feature/news/data/news_switch.dart';

/// Notifies the person of what is new, each time something is, once (ADR
/// 0054, D13), while the device's [NewsSwitch] is on, and has the instance
/// wake the device for it meanwhile. Nothing at first of what was there
/// before. What they read elsewhere meanwhile has its notification taken
/// back.
class NewsNotifier(
  final NewsSwitch _switch, {

  /// Whose app it runs in, as a tap on a notification finds it again.
  required final String person,
  required final NewsGateway _gateway,
  required final NewsReader _reader,

  /// The app's words in the device's language.
  required final Future<AppLocalizations> Function() _texts,

  /// What was told already, by its key, while notifications are on here.
  required final StoredDocument _told,

  /// Whether the person signed out here meanwhile.
  required final bool Function() _isSignedOut,
}) implements Disposable {
  var _isDisposed = false;

  /// Whether the instance was told to wake the device since the app opened.
  var _isWoken = false;

  late final _runs = CoalescingRunner(
    _run,
    onError: (error, _) =>
        log('News not told: ${error.runtimeType}', name: 'halkyon.news'),
  );

  /// Tells the person, now and whenever [_switch] changes.
  void start() {
    _switch.addListener(_changed);
    _changed();
  }

  void _changed() => unawaited(check());

  /// Tells what is new now; completes once it is, or can't be read.
  Future<void> check() => _isDisposed ? Future.value() : _runs.run();

  Future<void> _run() async {
    final told = await _read();
    if (!_switch.isOn) {
      if (told != null) {
        await _gateway.wake(isOn: false);
        await _forget(told);
      }
      _isWoken = false;
      return;
    }
    if (!_isWoken) {
      // Each time, as the session may be another one.
      await _gateway.wake(isOn: true);
      _isWoken = true;
    }
    final l10n = await _texts();
    final news = await _reader.read(l10n);
    if (told != null && _switch.isAllowed) {
      for (final each in news) {
        if (each.isNewSince(told[each.key]?.mark)) {
          await _switch.system.show(
            each,
            person: person,
            channel: l10n.newsChannel,
          );
        }
      }
      final keys = {for (final each in news) each.key};
      for (final MapEntry(:key, :value) in told.entries) {
        if (!keys.contains(key)) {
          await _switch.system.cancel(value.id);
        }
      }
    }
    await _told.write(
      jsonEncode({
        for (final each in news)
          each.key: [
            each.id,
            if (told?[each.key]?.mark case final before?
                when !each.isNewSince(before))
              before
            else
              each.mark,
          ],
      }),
    );
  }

  /// Takes the notifications back of what was [told].
  Future<void> _forget(Map<String, ({int id, String mark})> told) async {
    for (final each in told.values) {
      await _switch.system.cancel(each.id);
    }
    await _told.delete();
  }

  /// What was told; null before the first time, or where it can't be read, so
  /// that nothing is told twice at once.
  Future<Map<String, ({int id, String mark})>?> _read() async {
    try {
      final text = await _told.read();
      if (text == null) {
        return null;
      }
      return {
        for (final MapEntry(:key, :value)
            in (jsonDecode(text) as Map<String, Object?>).entries)
          if (value case [final int id, final String mark])
            key: (id: id, mark: mark),
      };
    } on Object catch (error) {
      log('What was told is unreadable: $error', name: 'halkyon.news');
      return null;
    }
  }

  /// Stops, once what is being told is. What was told to who signed out is
  /// no longer to be read on the device.
  @override
  Future<void> dispose() async {
    _switch.removeListener(_changed);
    _isDisposed = true;
    await _runs.idle;
    if (_isSignedOut()) {
      if (await _read() case final told?) {
        await _forget(told);
      }
    }
  }
}
