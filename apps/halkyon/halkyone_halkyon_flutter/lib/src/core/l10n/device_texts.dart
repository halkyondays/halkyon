import 'package:flutter/widgets.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/data/device_settings_store.dart';

/// The app's words in the device's language, chosen in Settings or else the
/// system's, where no widget asks: in a run woken by a push.
Future<AppLocalizations> deviceTexts(DeviceSettingsStore settings) async =>
    lookupAppLocalizations(
      resolveAppLocale([
        if ((await settings.read()).language case final tag?) localeOfTag(tag),
        ...WidgetsBinding.instance.platformDispatcher.locales,
      ], AppLocalizations.supportedLocales),
    );
