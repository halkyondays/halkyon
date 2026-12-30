import 'dart:convert';

import 'package:halkyone_app/src/passkey/passkey_answer_of.dart';
import 'package:halkyone_app/src/passkey/passkeys.dart';
import 'package:halkyone_passkey_page/hand_off.dart';

/// [Passkeys] of a web app (ADR 0088, D4): the browser asked by the page
/// itself, without the hand-off an app on Linux needs. A passkey is bound to
/// the instance's host, so the one made here signs in to the apps too, and
/// theirs here, where the password manager has it on both.
///
/// A browser lets a page ask for the passkeys of its own host or of one its
/// host is under: the web app on `app.halkyon.li` for `halkyon.li`
/// (ADR 0046, D3). On any other domain there are none here, and the password
/// signs in.
class const WebPasskeys({
  /// The instance, whose host the passkeys are bound to.
  required final Uri instance,

  /// The address of the page the app runs in.
  required final Uri page,

  /// Whether the browser has passkeys at all.
  required final bool inBrowser,

  /// Asks the browser's passkeys (`askBrowser`).
  required final Future<HandBack> Function(
    HandOffKind kind,
    Map<String, Object?> options,
  )
  ask,
}) implements Passkeys {
  @override
  Future<bool> supported() async => _supported;

  bool get _supported =>
      inBrowser &&
      (page.host == instance.host || page.host.endsWith('.${instance.host}'));

  @override
  Future<PasskeyAnswer> create(String optionsJson) =>
      _ask(HandOffKind.create, optionsJson);

  @override
  Future<PasskeyAnswer> get(String optionsJson) =>
      _ask(HandOffKind.get, optionsJson);

  Future<PasskeyAnswer> _ask(HandOffKind kind, String optionsJson) async {
    if (!_supported) {
      throw const PasskeyRefused(PasskeyRefusal.unsupported);
    }
    final options = (jsonDecode(optionsJson) as Map).cast<String, Object?>();
    return passkeyAnswerOf(await ask(kind, options));
  }
}
