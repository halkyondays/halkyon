/// The browser's own passkeys (`navigator.credentials`), asked from the page
/// this runs in: the instance's passkey page for an app on Linux (Halkyon's
/// ADR 0077, D11), and the web apps for themselves (ADR 0088, D4). For a
/// browser alone.
library;

import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math';
import 'dart:typed_data';

import 'package:halkyone_passkey_page/hand_off.dart';
import 'package:halkyone_passkey_page/webauthn_json.dart';
import 'package:web/web.dart';

/// Whether this browser has passkeys to ask, on this page: WebAuthn is there
/// in a secure context alone (HTTPS, or localhost).
bool get browserHasPasskeys =>
    window.isSecureContext &&
    globalContext.has('PublicKeyCredential') &&
    (window.navigator as JSObject).has('credentials');

/// The browser's passkeys asked for [kind] with [options], WebAuthn's options
/// as the server gives them (their bytes base64url); what goes wrong, said.
Future<HandBack> askBrowser(
  HandOffKind kind,
  Map<String, Object?> options,
) async {
  try {
    switch (kind) {
      case HandOffKind.create:
        return await _create(options);
      case HandOffKind.get:
        final got = await _get(requestOptions(options));
        return got == null
            ? const HandBackRefused(HandBackRefusal.cancelled)
            : HandBackAnswer(_answer(got));
    }
  } on Object catch (error) {
    return _refusal(error);
  }
}

/// A passkey made, with its PRF output: where making it gave none, asked of
/// it at once, as a sign-in whose answer goes nowhere else.
Future<HandBack> _create(Map<String, Object?> json) async {
  final made = await window.navigator.credentials
      .create(
        _js({'publicKey': creationOptions(json)})! as CredentialCreationOptions,
      )
      .toDart;
  if (made == null) {
    return const HandBackRefused(HandBackRefusal.cancelled);
  }
  final credential = made as PublicKeyCredential;
  final response = credential.response as AuthenticatorAttestationResponse;
  final rawId = _bytes(credential.rawId)!;
  var prf = _prf(credential);
  if (prf == null) {
    final challenge = Uint8List.fromList(
      List.generate(32, (_) => Random.secure().nextInt(256)),
    );
    final got = await _get(prfRequestOptions(json, rawId, challenge));
    if (got == null) {
      return const HandBackRefused(HandBackRefusal.cancelled);
    }
    prf = _prf(got);
    if (prf == null) {
      return const HandBackRefused(HandBackRefusal.noPrf);
    }
  }
  return HandBackAnswer(
    jsonEncode(
      registrationJson(
        rawId: rawId,
        clientDataJson: _bytes(response.clientDataJSON)!,
        attestationObject: _bytes(response.attestationObject)!,
        transports: [
          for (final transport in response.getTransports().toDart)
            transport.toDart,
        ],
        attachment: credential.authenticatorAttachment,
        prf: prf,
      ),
    ),
  );
}

/// A sign-in by a passkey for [options]; null where none came.
Future<PublicKeyCredential?> _get(Map<String, Object?> options) async {
  final got = await window.navigator.credentials
      .get(_js({'publicKey': options})! as CredentialRequestOptions)
      .toDart;
  return got as PublicKeyCredential?;
}

/// A sign-in's answer as JSON.
String _answer(PublicKeyCredential credential) {
  final response = credential.response as AuthenticatorAssertionResponse;
  return jsonEncode(
    authenticationJson(
      rawId: _bytes(credential.rawId)!,
      clientDataJson: _bytes(response.clientDataJSON)!,
      authenticatorData: _bytes(response.authenticatorData)!,
      signature: _bytes(response.signature)!,
      userHandle: _bytes(response.userHandle),
      attachment: credential.authenticatorAttachment,
      prf: _prf(credential),
    ),
  );
}

/// The PRF output [credential] gave for the first salt, 32 bytes; null where
/// none came.
Uint8List? _prf(PublicKeyCredential credential) {
  final outputs = credential.getClientExtensionResults() as JSObject;
  final prf = outputs.getProperty<JSObject?>('prf'.toJS);
  final results = prf?.getProperty<JSObject?>('results'.toJS);
  final first = _bytes(results?.getProperty<JSAny?>('first'.toJS));
  return first != null && first.length == 32 ? first : null;
}

/// What a rejected WebAuthn call says, as the app reads it.
HandBack _refusal(Object error) {
  // a DOMException, as WebAuthn rejects with, is caught as a JS object
  // ignore: invalid_runtime_check_with_js_interop_types
  if (error is JSObject && error.isA<DOMException>()) {
    final exception = error as DOMException;
    return switch (exception.name) {
      // closed, timed out, or no passkey there: browsers don't tell them apart
      'NotAllowedError' || 'AbortError' => const HandBackRefused(
        HandBackRefusal.cancelled,
      ),
      'NotSupportedError' => const HandBackRefused(
        HandBackRefusal.unsupported,
      ),
      _ => HandBackRefused(
        HandBackRefusal.failed,
        '${exception.name}: ${exception.message}',
      ),
    };
  }
  return HandBackRefused(HandBackRefusal.failed, '$error');
}

/// The bytes of an ArrayBuffer or a view of one; null for anything else.
Uint8List? _bytes(JSAny? value) {
  // the browser gives ArrayBuffers, some fields views of them
  if (value.isA<JSArrayBuffer>()) {
    return Uint8List.fromList((value! as JSArrayBuffer).toDart.asUint8List());
  }
  if (value.isA<JSUint8Array>()) {
    return Uint8List.fromList((value! as JSUint8Array).toDart);
  }
  return null;
}

/// [value], a JSON-like Dart value with [Uint8List]s for bytes, as
/// JavaScript's.
JSAny? _js(Object? value) {
  switch (value) {
    case null:
      return null;
    case final Uint8List bytes:
      return bytes.toJS;
    case final String text:
      return text.toJS;
    case final bool flag:
      return flag.toJS;
    case final num number:
      return number.toJS;
    case final Map<String, Object?> map:
      final object = JSObject();
      for (final MapEntry(:key, :value) in map.entries) {
        object.setProperty(key.toJS, _js(value));
      }
      return object;
    case final List<Object?> list:
      return [for (final item in list) _js(item)].toJS;
  }
  throw ArgumentError.value(value, 'value', 'not JSON-like');
}
