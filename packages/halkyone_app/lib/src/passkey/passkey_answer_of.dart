import 'package:halkyone_app/src/passkey/passkeys.dart';
import 'package:halkyone_passkey_page/hand_off.dart';

/// The passkey's answer the browser gave ([handBack]), from the page itself or
/// handed to an app on Linux; a [PasskeyRefused] where it gave none.
PasskeyAnswer passkeyAnswerOf(HandBack handBack) => switch (handBack) {
  HandBackAnswer(:final responseJson) => PasskeyAnswer.of(responseJson),
  HandBackRefused(:final reason, :final message) => throw PasskeyRefused(
    switch (reason) {
      HandBackRefusal.cancelled => PasskeyRefusal.cancelled,
      HandBackRefusal.unsupported => PasskeyRefusal.unsupported,
      HandBackRefusal.noPrf => PasskeyRefusal.noPrf,
      HandBackRefusal.failed => PasskeyRefusal.failed,
    },
    message,
  ),
};
