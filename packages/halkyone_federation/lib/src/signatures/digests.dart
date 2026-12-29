import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// The `Digest` header of [body], which draft-cavage signatures cover.
String digestOf(Uint8List body) =>
    'SHA-256=${base64.encode(sha256.convert(body).bytes)}';

/// The `Content-Digest` header of [body] (RFC 9530), which RFC 9421
/// signatures cover.
String contentDigestOf(Uint8List body) =>
    'sha-256=:${base64.encode(sha256.convert(body).bytes)}:';

/// Whether [header], a `Digest`, is of [body]: one of SHA-256 at least, and
/// each it knows right.
bool isDigestOf(String header, Uint8List body) =>
    _matches(header, body, (value) => value);

/// Whether [header], a `Content-Digest`, is of [body], as [isDigestOf].
bool isContentDigestOf(String header, Uint8List body) => _matches(
  header,
  body,
  (value) => value.length >= 2 && value.startsWith(':') && value.endsWith(':')
      ? value.substring(1, value.length - 1)
      : null,
);

bool _matches(
  String header,
  Uint8List body,
  String? Function(String value) base64In,
) {
  var known = 0;
  for (final part in header.split(',')) {
    final at = part.indexOf('=');
    if (at < 0) {
      return false;
    }
    final hash = switch (part.substring(0, at).trim().toLowerCase()) {
      'sha-256' => sha256,
      'sha-512' => sha512,
      _ => null,
    };
    if (hash == null) {
      continue;
    }
    if (base64In(part.substring(at + 1).trim()) !=
        base64.encode(hash.convert(body).bytes)) {
      return false;
    }
    known++;
  }
  return known > 0;
}
