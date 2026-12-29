import 'dart:convert';
import 'dart:typed_data';

// The little of ASN.1's DER that keys are written in: other servers' public
// keys are read with it, so every length is checked against what is there.

const derInteger = 0x02;
const derBitString = 0x03;
const derOctetString = 0x04;
const _null = 0x05;
const _objectIdentifier = 0x06;
const derSequence = 0x30;

/// `rsaEncryption` (1.2.840.113549.1.1.1) with its NULL parameters.
final Uint8List rsaAlgorithm = derEncode(derSequence, [
  ...derEncode(_objectIdentifier, const [
    0x2a, 0x86, 0x48, 0x86, 0xf7, 0x0d, 0x01, 0x01, 0x01, //
  ]),
  ...derEncode(_null, const []),
]);

/// Reads DER values one after another. Everything throws a [FormatException]
/// where the bytes aren't what is asked for.
final class DerReader(final Uint8List _bytes) {
  var _at = 0;

  /// Whether every byte was read.
  bool get isDone => _at == _bytes.length;

  /// The tag of the next value; null at the end.
  int? get nextTag => isDone ? null : _bytes[_at];

  /// The content of the next value, which must have [tag].
  Uint8List read(int tag) {
    if (nextTag != tag) {
      throw const FormatException('Not the DER value expected.');
    }
    _at++;
    final length = _length();
    if (length > _bytes.length - _at) {
      throw const FormatException('DER value cut short.');
    }
    return Uint8List.sublistView(_bytes, _at, _at += length);
  }

  /// The next value, an integer, which must not be negative.
  BigInt readInteger() {
    final content = read(derInteger);
    if (content.isEmpty || content.first >= 0x80) {
      throw const FormatException('Not a positive DER integer.');
    }
    return unsignedInteger(content);
  }

  int _length() {
    if (isDone) {
      throw const FormatException('DER value cut short.');
    }
    final first = _bytes[_at++];
    if (first < 0x80) {
      return first;
    }
    final count = first & 0x7f;
    if (count == 0 || count > 3 || count > _bytes.length - _at) {
      throw const FormatException('Not a usable DER length.');
    }
    var length = 0;
    for (var i = 0; i < count; i++) {
      length = length << 8 | _bytes[_at++];
    }
    return length;
  }
}

/// A DER value of [tag] with [content].
Uint8List derEncode(int tag, List<int> content) {
  final length = content.length;
  return Uint8List.fromList([
    tag,
    if (length < 0x80)
      length
    else if (length < 0x100) ...[
      0x81,
      length,
    ] else if (length < 0x10000) ...[
      0x82,
      length >> 8,
      length & 0xff,
    ] else ...[
      0x83,
      length >> 16,
      length >> 8 & 0xff,
      length & 0xff,
    ],
    ...content,
  ]);
}

/// [value], not negative, as a DER integer.
Uint8List derEncodeInteger(BigInt value) {
  final bytes = unsignedBytes(value);
  return derEncode(derInteger, [
    if (bytes.isEmpty || bytes.first >= 0x80) 0,
    ...bytes,
  ]);
}

/// The number [bytes] are, the most significant first.
BigInt unsignedInteger(List<int> bytes) {
  final hex = StringBuffer();
  for (final byte in bytes) {
    hex.write(byte.toRadixString(16).padLeft(2, '0'));
  }
  return hex.isEmpty ? BigInt.zero : BigInt.parse('$hex', radix: 16);
}

/// The bytes of [value], not negative, the most significant first; none for
/// zero.
Uint8List unsignedBytes(BigInt value) {
  if (value == BigInt.zero) {
    return Uint8List(0);
  }
  var hex = value.toRadixString(16);
  if (hex.length.isOdd) {
    hex = '0$hex';
  }
  return Uint8List.fromList([
    for (var i = 0; i < hex.length; i += 2)
      int.parse(hex.substring(i, i + 2), radix: 16),
  ]);
}

/// [der] as PEM, labelled [label].
String pemEncode(String label, Uint8List der) {
  final text = base64.encode(der);
  return [
    '-----BEGIN $label-----',
    for (var i = 0; i < text.length; i += 64)
      text.substring(i, i + 64 > text.length ? text.length : i + 64),
    '-----END $label-----',
    '',
  ].join('\n');
}

final _pem = RegExp(
  r'-----BEGIN ([A-Z ]+)-----([A-Za-z0-9+/=\s]+)-----END \1-----',
);

/// The first PEM block of [text]: its label and its DER. Throws a
/// [FormatException] where there is none.
({String label, Uint8List der}) pemDecode(String text) {
  final match = _pem.firstMatch(text);
  if (match == null) {
    throw const FormatException('Not PEM.');
  }
  return (
    label: match[1]!,
    der: base64.decode(match[2]!.replaceAll(RegExp(r'\s'), '')),
  );
}
