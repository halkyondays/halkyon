import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:halkyone_federation/src/crypto/base58.dart';

/// What marks an Ed25519 public key in a multikey (multicodec `ed25519-pub`).
const _multicodec = [0xed, 0x01];

/// The Ed25519 public key of [multikey], as an actor's `assertionMethod`
/// shows it (FEP-521a). Throws a [FormatException] for any other key.
Uint8List ed25519PublicKeyOf(String multikey) {
  final bytes = multibaseDecode(multikey);
  if (bytes.length != 34 ||
      bytes[0] != _multicodec[0] ||
      bytes[1] != _multicodec[1]) {
    throw const FormatException('Not an Ed25519 multikey.');
  }
  return Uint8List.sublistView(bytes, 2);
}

/// Whether [signature] over [message] is [publicKey]'s.
Future<bool> verifyEd25519(
  Uint8List message, {
  required Uint8List signature,
  required Uint8List publicKey,
}) async {
  if (signature.length != 64 || publicKey.length != 32) {
    return false;
  }
  return await Ed25519().verify(
    message,
    signature: Signature(
      signature,
      publicKey: SimplePublicKey(publicKey, type: KeyPairType.ed25519),
    ),
  );
}

/// An Ed25519 key pair, which signs an actor's activities themselves.
final class Ed25519KeyPair._(
  /// The 32 bytes the pair follows from, to be kept secret.
  final Uint8List seed,
  final SimpleKeyPair _keys,
  final SimplePublicKey _publicKey,
) {
  /// The key pair of [seed], 32 bytes.
  static Future<Ed25519KeyPair> fromSeed(Uint8List seed) async {
    final keys = await Ed25519().newKeyPairFromSeed(seed);
    return Ed25519KeyPair._(seed, keys, await keys.extractPublicKey());
  }

  /// A new key pair.
  static Future<Ed25519KeyPair> generate() {
    final random = Random.secure();
    return fromSeed(
      Uint8List.fromList([for (var i = 0; i < 32; i++) random.nextInt(256)]),
    );
  }

  /// The public key as a multikey, which actors show.
  String get multikey => multibaseEncode([..._multicodec, ..._publicKey.bytes]);

  /// The signature over [message].
  Future<Uint8List> sign(Uint8List message) async => Uint8List.fromList(
    (await Ed25519().sign(message, keyPair: _keys)).bytes,
  );
}
