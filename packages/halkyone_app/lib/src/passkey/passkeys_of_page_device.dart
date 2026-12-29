import 'package:halkyone_app/src/passkey/no_passkeys.dart';
import 'package:halkyone_app/src/passkey/passkeys.dart';

/// The passkeys of the page the app runs in: a device's app runs in none.
Passkeys passkeysOfPage(Uri instance) => const NoPasskeys();
