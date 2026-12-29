import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_federation_server/src/key_sealing.dart';
import 'package:test/test.dart';

void main() {
  final sealing = KeySealing('a' * 32);
  final secret = utf8.encode('a private key');

  Future<ByteData> sealed() =>
      sealing.seal(secret, identifier: 'ada', kind: 'rsa');

  test('a key opens for its own actor and kind alone', () async {
    final box = await sealed();
    expect(await sealing.open(box, identifier: 'ada', kind: 'rsa'), secret);
    for (final (identifier, kind) in [('eve', 'rsa'), ('ada', 'ed25519')]) {
      await expectLater(
        sealing.open(box, identifier: identifier, kind: kind),
        throwsStateError,
      );
    }
    await expectLater(
      KeySealing('b' * 32).open(box, identifier: 'ada', kind: 'rsa'),
      throwsStateError,
    );
  });

  test('one changed anywhere, or cut, does not open', () async {
    final bytes = Uint8List.sublistView(await sealed());
    for (var i = 0; i < bytes.length; i++) {
      final changed = Uint8List.fromList(bytes)..[i] ^= 1;
      await expectLater(
        sealing.open(
          ByteData.sublistView(changed),
          identifier: 'ada',
          kind: 'rsa',
        ),
        throwsStateError,
        reason: 'byte $i',
      );
    }
    await expectLater(
      sealing.open(ByteData(3), identifier: 'ada', kind: 'rsa'),
      throwsStateError,
    );
  });

  test('without a password, or with a short one, nothing is sealed', () {
    for (final password in [null, '', 'a' * 31]) {
      expect(() => KeySealing(password), throwsStateError);
    }
  });
}
