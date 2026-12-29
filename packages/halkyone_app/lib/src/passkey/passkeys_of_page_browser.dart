import 'package:halkyone_app/src/passkey/passkeys.dart';
import 'package:halkyone_app/src/passkey/web_passkeys.dart';
import 'package:halkyone_passkey_page/ask_browser.dart';

/// The passkeys of the page the app runs in: the browser's, for [instance].
Passkeys passkeysOfPage(Uri instance) => WebPasskeys(
  instance: instance,
  page: Uri.base,
  inBrowser: browserHasPasskeys,
  ask: askBrowser,
);
