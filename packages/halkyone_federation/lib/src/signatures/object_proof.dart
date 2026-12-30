import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:halkyone_federation/src/crypto/base58.dart';
import 'package:halkyone_federation/src/crypto/canonical_json.dart';
import 'package:halkyone_federation/src/crypto/ed25519_keys.dart';

// Object integrity proofs (FEP-8b32): a signature within the activity
// itself, so it holds whoever passes the activity on, where an HTTP
// signature holds for the one request.

const _cryptosuite = 'eddsa-jcs-2022';

/// The JSON-LD context that names a proof's terms.
const dataIntegrityContext = 'https://w3id.org/security/data-integrity/v2';

/// [document] with a proof made with [key], whose address is
/// [verificationMethod], at [now].
Future<Map<String, Object?>> withProof(
  Map<String, Object?> document, {
  required Uri verificationMethod,
  required Ed25519KeyPair key,
  required DateTime now,
}) async {
  final unsigned = {...document}..remove('proof');
  final proof = {
    '@context': ?unsigned['@context'],
    'type': 'DataIntegrityProof',
    'cryptosuite': _cryptosuite,
    'verificationMethod': '$verificationMethod',
    'proofPurpose': 'assertionMethod',
    // To the second, as the specification's own examples.
    'created': '${now.toUtc().toIso8601String().split('.').first}Z',
  };
  final signature = await key.sign(_hashed(proof, unsigned));
  return {
    ...unsigned,
    'proof': {...proof, 'proofValue': multibaseEncode(signature)},
  };
}

/// The address of the key [document]'s proof says it was made with; null
/// where it has no proof of the kind read here.
Uri? proofKeyOf(Map<String, Object?> document) => switch (document['proof']) {
  {
    'type': 'DataIntegrityProof',
    'cryptosuite': _cryptosuite,
    'proofPurpose': 'assertionMethod',
    'verificationMethod': final String method,
    'proofValue': String(),
  } =>
    Uri.tryParse(method),
  _ => null,
};

/// Whether [document]'s proof is over it as it stands, by [publicKey], and
/// hasn't expired at [now]; with [madeAfter], also that it says to have been
/// made since then.
Future<bool> isProofValid(
  Map<String, Object?> document, {
  required Uint8List publicKey,
  required DateTime now,
  DateTime? madeAfter,
}) async {
  if (proofKeyOf(document) == null) {
    return false;
  }
  final proof = {...document['proof']! as Map<String, Object?>};
  final value = proof.remove('proofValue')! as String;
  if (proof['expires'] case final expires?) {
    final moment = expires is String ? DateTime.tryParse(expires) : null;
    if (moment == null || moment.isBefore(now)) {
      return false;
    }
  }
  if (madeAfter != null) {
    final created = proof['created'];
    final moment = created is String ? DateTime.tryParse(created) : null;
    if (moment == null ||
        moment.isBefore(madeAfter) ||
        moment.isAfter(now.add(const Duration(hours: 1)))) {
      return false;
    }
  }
  final unsigned = {...document}
    ..remove('proof')
    // A linked data signature is made after the proof, and so isn't of it.
    ..remove('signature');
  if (proof['@context'] case final context?) {
    if (!_startsWith(_list(unsigned['@context']), _list(context))) {
      return false;
    }
    unsigned['@context'] = context;
  }
  try {
    return await verifyEd25519(
      _hashed(proof, unsigned),
      signature: multibaseDecode(value),
      publicKey: publicKey,
    );
  } on FormatException {
    return false;
  }
}

/// What a proof signs: the hash of its own terms, then the document's.
Uint8List _hashed(Map<String, Object?> proof, Map<String, Object?> document) =>
    Uint8List.fromList([
      ...sha256.convert(utf8.encode(canonicalJson(proof))).bytes,
      ...sha256.convert(utf8.encode(canonicalJson(document))).bytes,
    ]);

List<Object?> _list(Object? value) => value is List<Object?> ? value : [value];

bool _startsWith(List<Object?> list, List<Object?> start) {
  if (list.length < start.length) {
    return false;
  }
  for (final (i, item) in start.indexed) {
    if (canonicalJson(list[i]) != canonicalJson(item)) {
      return false;
    }
  }
  return true;
}
