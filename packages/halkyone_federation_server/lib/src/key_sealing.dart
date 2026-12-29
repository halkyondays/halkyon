import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:cryptography/cryptography.dart';

/// Seals the actors' private keys for the database with XChaCha20-Poly1305,
/// under a key derived from the instance's `federationKey`, which stays
/// outside it. Each is bound to its actor and its kind, so that one copied
/// into another row no longer opens.
final class KeySealing {
  /// Seals under [federationKey], the password of that name, by way of
  /// HMAC-SHA256 over a label, so that what the operator typed is never used as
  /// it stands. Throws a [StateError] for none, and for one too short.
  factory KeySealing(String? federationKey) {
    if (federationKey == null || federationKey.length < 32) {
      throw StateError(
        'Federation needs the password federationKey '
        '(SERVERPOD_PASSWORD_federationKey), of at least 32 characters.',
      );
    }
    return KeySealing._(federationKey);
  }

  KeySealing._(String federationKey)
    : _key = SecretKey(
        crypto.Hmac(
          crypto.sha256,
          utf8.encode(federationKey),
        ).convert(utf8.encode('halkyone federation keys v1')).bytes,
      );

  final SecretKey _key;

  static final _aead = Xchacha20.poly1305Aead();

  /// The format's version, the first byte of what is sealed.
  static const _version = 1;

  static const _nonceLength = 24;

  static const _tagLength = 16;

  static List<int> _boundTo(String identifier, String kind) =>
      utf8.encode('halkyone federation v1|$kind|$identifier');

  /// [secret], the key of the kind [kind] of [identifier], sealed: the
  /// version, a random nonce, the cipher text and its tag.
  Future<ByteData> seal(
    List<int> secret, {
    required String identifier,
    required String kind,
  }) async {
    final box = await _aead.encrypt(
      secret,
      secretKey: _key,
      nonce: _aead.newNonce(),
      aad: _boundTo(identifier, kind),
    );
    return ByteData.sublistView(
      Uint8List.fromList([
        _version,
        ...box.nonce,
        ...box.cipherText,
        ...box.mac.bytes,
      ]),
    );
  }

  /// What [seal] sealed for the same [identifier] and [kind]; throws a
  /// [StateError] where it doesn't open.
  Future<Uint8List> open(
    ByteData sealed, {
    required String identifier,
    required String kind,
  }) async {
    final bytes = Uint8List.sublistView(sealed);
    if (bytes.length < 1 + _nonceLength + _tagLength || bytes[0] != _version) {
      throw StateError("An actor's key is in an unknown format.");
    }
    try {
      return Uint8List.fromList(
        await _aead.decrypt(
          SecretBox(
            bytes.sublist(1 + _nonceLength, bytes.length - _tagLength),
            nonce: bytes.sublist(1, 1 + _nonceLength),
            mac: Mac(bytes.sublist(bytes.length - _tagLength)),
          ),
          secretKey: _key,
          aad: _boundTo(identifier, kind),
        ),
      );
    } on SecretBoxAuthenticationError {
      throw StateError(
        "An actor's key doesn't open: federationKey is another one, or the "
        'key was changed.',
      );
    }
  }
}
