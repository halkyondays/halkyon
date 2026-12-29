import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:halkyone_federation/src/crypto/der.dart';
import 'package:pointycastle/export.dart';

/// The size of the keys made here: what the fediverse signs with.
const _modulusBits = 2048;

/// The identifier of SHA-256 in an RSASSA-PKCS1-v1_5 signature.
const _sha256Identifier = '0609608648016503040201';

/// An RSA public key, as another server's actor shows it. It checks
/// RSASSA-PKCS1-v1_5 signatures over SHA-256.
final class RsaPublicKey._(final RSAPublicKey _key) {
  /// The key in [pem], as `PUBLIC KEY` (SPKI) or `RSA PUBLIC KEY` (PKCS #1).
  /// Throws a [FormatException] for anything else, and for a key of fewer
  /// than [minBits] bits, which others could break, or so large that
  /// checking a signature would keep the server busy.
  factory fromPem(String pem, {int minBits = _modulusBits}) {
    final (:label, :der) = pemDecode(pem);
    final outer = DerReader(DerReader(der).read(derSequence));
    final DerReader numbers;
    switch (label) {
      case 'RSA PUBLIC KEY':
        numbers = outer;
      case 'PUBLIC KEY':
        final algorithm = derEncode(derSequence, outer.read(derSequence));
        if (!_sameBytes(algorithm, rsaAlgorithm)) {
          throw const FormatException('Not an RSA key.');
        }
        final bits = outer.read(derBitString);
        if (bits.isEmpty || bits.first != 0) {
          throw const FormatException('Not whole bytes.');
        }
        numbers = DerReader(
          DerReader(Uint8List.sublistView(bits, 1)).read(derSequence),
        );
      default:
        throw FormatException('No public key: $label');
    }
    final modulus = numbers.readInteger();
    final exponent = numbers.readInteger();
    if (modulus.bitLength < minBits ||
        modulus.bitLength > 8192 ||
        modulus.isEven ||
        exponent.isEven ||
        exponent < BigInt.from(3) ||
        exponent.bitLength > 32) {
      throw const FormatException('Not an RSA key of a usable size.');
    }
    return RsaPublicKey._(RSAPublicKey(modulus, exponent));
  }

  /// Whether [signature] over [message] is this key's.
  bool verify(Uint8List message, Uint8List signature) {
    final signer = RSASigner(SHA256Digest(), _sha256Identifier)
      ..init(false, PublicKeyParameter<RSAPublicKey>(_key));
    try {
      return signer.verifySignature(message, RSASignature(signature));
    } on Object {
      // Of another length, or not a signature at all once opened.
      return false;
    }
  }

  /// The key as `PUBLIC KEY` (SPKI), which actors show.
  String toPem() => pemEncode(
    'PUBLIC KEY',
    derEncode(derSequence, [
      ...rsaAlgorithm,
      ...derEncode(derBitString, [
        0,
        ...derEncode(derSequence, [
          ...derEncodeInteger(_key.modulus!),
          ...derEncodeInteger(_key.exponent!),
        ]),
      ]),
    ]),
  );
}

/// An RSA key pair, which signs an actor's requests.
final class RsaKeyPair._(final RSAPrivateKey _key) {
  /// The key pair in [pem], as `PRIVATE KEY` (PKCS #8, what [toPem] writes)
  /// or `RSA PRIVATE KEY` (PKCS #1). Throws a [FormatException] for anything
  /// else.
  factory fromPem(String pem) {
    final (:label, :der) = pemDecode(pem);
    final outer = DerReader(DerReader(der).read(derSequence))
      // The version, 0 in both.
      ..readInteger();
    final DerReader numbers;
    switch (label) {
      case 'RSA PRIVATE KEY':
        numbers = outer;
      case 'PRIVATE KEY':
        outer.read(derSequence);
        numbers = DerReader(
          DerReader(outer.read(derOctetString)).read(derSequence),
        )..readInteger();
      default:
        throw FormatException('No private key: $label');
    }
    final modulus = numbers.readInteger();
    // The public exponent, which follows from the others.
    numbers.readInteger();
    return RsaKeyPair._(
      RSAPrivateKey(
        modulus,
        numbers.readInteger(),
        numbers.readInteger(),
        numbers.readInteger(),
      ),
    );
  }

  /// A new key pair, made on an isolate of its own, as finding its primes
  /// takes a second or more.
  static Future<RsaKeyPair> generate() async =>
      RsaKeyPair.fromPem(await Isolate.run(_newKeyPem));

  /// The half others check signatures with.
  final RsaPublicKey publicKey = RsaPublicKey._(
    RSAPublicKey(_key.modulus!, _key.publicExponent!),
  );

  /// The signature over [message].
  Uint8List sign(Uint8List message) {
    final signer = RSASigner(SHA256Digest(), _sha256Identifier)
      ..init(true, PrivateKeyParameter<RSAPrivateKey>(_key));
    return signer.generateSignature(message).bytes;
  }

  /// The key pair as `PRIVATE KEY` (PKCS #8), to be kept secret.
  String toPem() {
    final d = _key.privateExponent!;
    final p = _key.p!;
    final q = _key.q!;
    return pemEncode(
      'PRIVATE KEY',
      derEncode(derSequence, [
        ...derEncodeInteger(BigInt.zero),
        ...rsaAlgorithm,
        ...derEncode(
          derOctetString,
          derEncode(derSequence, [
            for (final number in [
              BigInt.zero,
              _key.modulus!,
              _key.publicExponent!,
              d,
              p,
              q,
              d % (p - BigInt.one),
              d % (q - BigInt.one),
              q.modInverse(p),
            ])
              ...derEncodeInteger(number),
          ]),
        ),
      ]),
    );
  }
}

String _newKeyPem() {
  final secure = Random.secure();
  final random = FortunaRandom()
    ..seed(
      KeyParameter(
        Uint8List.fromList([for (var i = 0; i < 32; i++) secure.nextInt(256)]),
      ),
    );
  final generator = RSAKeyGenerator()
    ..init(
      ParametersWithRandom(
        RSAKeyGeneratorParameters(BigInt.from(65537), _modulusBits, 64),
        random,
      ),
    );
  return RsaKeyPair._(generator.generateKeyPair().privateKey).toPem();
}

bool _sameBytes(List<int> a, List<int> b) {
  if (a.length != b.length) {
    return false;
  }
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) {
      return false;
    }
  }
  return true;
}
