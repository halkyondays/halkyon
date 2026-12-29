import 'dart:convert';
import 'dart:typed_data';

const _alphabet = '123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz';

/// The longest text [multibaseDecode] reads: keys and signatures are far
/// shorter, and base 58 takes time quadratic in its length.
const _maxEncoded = 256;

/// [bytes] in base 58 with Bitcoin's alphabet, after multibase's `z`.
String multibaseEncode(List<int> bytes) {
  final digits = <int>[];
  for (final byte in bytes) {
    var carry = byte;
    for (var i = 0; i < digits.length; i++) {
      carry += digits[i] << 8;
      digits[i] = carry % 58;
      carry ~/= 58;
    }
    while (carry > 0) {
      digits.add(carry % 58);
      carry ~/= 58;
    }
  }
  final text = StringBuffer('z')
    ..write('1' * bytes.takeWhile((byte) => byte == 0).length);
  for (final digit in digits.reversed) {
    text.write(_alphabet[digit]);
  }
  return '$text';
}

/// The bytes of [text] in multibase: base 58 (`z`), or base 64 for URLs
/// without padding (`u`), as FEP-521a advises to read too. Throws a
/// [FormatException] for anything else.
Uint8List multibaseDecode(String text) {
  if (text.length < 2 || text.length > _maxEncoded) {
    throw const FormatException('Not a multibase value of a usable length.');
  }
  final encoded = text.substring(1);
  return switch (text[0]) {
    'z' => _base58Decode(encoded),
    'u' => base64Url.decode(base64Url.normalize(encoded)),
    _ => throw const FormatException('Neither base 58 nor base 64 for URLs.'),
  };
}

Uint8List _base58Decode(String text) {
  final bytes = <int>[];
  for (final character in text.split('')) {
    var carry = _alphabet.indexOf(character);
    if (carry < 0) {
      throw FormatException('No base 58 digit: $character');
    }
    for (var i = 0; i < bytes.length; i++) {
      carry += bytes[i] * 58;
      bytes[i] = carry & 0xff;
      carry >>= 8;
    }
    while (carry > 0) {
      bytes.add(carry & 0xff);
      carry >>= 8;
    }
  }
  final zeros = text.split('').takeWhile((digit) => digit == '1').length;
  return Uint8List.fromList([...List.filled(zeros, 0), ...bytes.reversed]);
}
