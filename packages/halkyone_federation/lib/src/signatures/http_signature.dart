import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:halkyone_federation/src/crypto/rsa_keys.dart';
import 'package:halkyone_federation/src/net/http_message.dart';
import 'package:halkyone_federation/src/signatures/cavage.dart';
import 'package:halkyone_federation/src/signatures/digests.dart';
import 'package:halkyone_federation/src/signatures/rfc9421.dart';

/// The two ways the fediverse signs HTTP requests.
enum HttpSignatureStyle() {
  /// draft-cavage-http-signatures-12, which every server understands.
  cavage,

  /// HTTP Message Signatures, the standard that came of it.
  rfc9421,
}

/// A signature a request carries, read but not yet checked.
final class HttpSignature({
  required final HttpSignatureStyle style,

  /// The address of the key it says it was made with.
  required final String keyId,

  /// What it covers, as its style names it.
  required final Set<String> covered,

  /// The text it is over.
  required final String base,
  required final Uint8List signature,

  /// When it was made, by its own word or the `Date` it covers.
  final DateTime? created,
  final DateTime? expires,
}) {
  /// Whether [key] made it.
  bool isBy(RsaPublicKey key) => key.verify(utf8.encode(base), signature);

  /// Why [request] can't rest on this signature, whoever made it: what it
  /// leaves open to change, its age, or a body it isn't of; null where it
  /// can. [window] is how far its moment may lie from [now], either way, as
  /// clocks differ and queues hold requests back.
  String? refusal(
    HttpMessage request, {
    required DateTime now,
    required Duration window,
  }) {
    final missing = switch (style) {
      HttpSignatureStyle.cavage => missingFromCavage(request, covered),
      HttpSignatureStyle.rfc9421 => missingFromRfc9421(request, covered),
    };
    if (missing != null) {
      return 'The signature does not cover $missing.';
    }
    final created = this.created;
    if (created == null) {
      return 'The signature does not say when it was made.';
    }
    if (created.difference(now).abs() > window) {
      return 'The signature is too old, or from the future.';
    }
    if (expires?.isBefore(now) ?? false) {
      return 'The signature has expired.';
    }
    if (request.method == 'POST') {
      final isOfBody = switch (style) {
        HttpSignatureStyle.cavage => isDigestOf(
          request.headers['digest'] ?? '',
          request.body,
        ),
        HttpSignatureStyle.rfc9421 => isContentDigestOf(
          request.headers['content-digest'] ?? '',
          request.body,
        ),
      };
      if (!isOfBody) {
        return 'The digest is not of the body.';
      }
    }
    return null;
  }
}

/// The signatures [request] carries, the newer style's first; none where
/// there are none it can read.
List<HttpSignature> httpSignaturesOf(HttpMessage request) => [
  ...rfc9421SignaturesOf(request),
  ?cavageSignatureOf(request),
];

/// [request] signed with [key], whose address is [keyId], in [style], at
/// [now].
HttpMessage signRequest(
  HttpMessage request, {
  required HttpSignatureStyle style,
  required Uri keyId,
  required RsaKeyPair key,
  required DateTime now,
}) {
  final dated = request.withHeaders({
    'host': request.authority,
    'date': HttpDate.format(now),
  });
  return switch (style) {
    HttpSignatureStyle.cavage => signCavage(dated, keyId: keyId, key: key),
    HttpSignatureStyle.rfc9421 => signRfc9421(
      dated,
      keyId: keyId,
      key: key,
      now: now,
    ),
  };
}
