import 'dart:convert';

/// The deepest [decodeJsonObject] lets objects and lists nest. Activities
/// nest a handful of levels; a body of a million brackets would otherwise
/// exhaust the stack of whatever walks it.
const maxJsonDepth = 64;

/// The integers a double holds exactly end here, in JSON as in JavaScript.
const _maxExactInteger = 9007199254740992;

/// The JSON object in [bytes]. Throws a [FormatException] for anything else,
/// and for one nested deeper than [maxJsonDepth].
Map<String, Object?> decodeJsonObject(List<int> bytes) {
  var depth = 0;
  var inString = false;
  var escaped = false;
  for (final byte in bytes) {
    if (inString) {
      if (escaped) {
        escaped = false;
      } else if (byte == 0x5c) {
        escaped = true;
      } else if (byte == 0x22) {
        inString = false;
      }
      continue;
    }
    switch (byte) {
      case 0x22:
        inString = true;
      case 0x5b || 0x7b:
        if (++depth > maxJsonDepth) {
          throw const FormatException('JSON nested too deeply.');
        }
      case 0x5d || 0x7d:
        depth--;
    }
  }
  return switch (jsonDecode(utf8.decode(bytes))) {
    final Map<String, Object?> object => object,
    _ => throw const FormatException('Not a JSON object.'),
  };
}

/// [value] in JSON's canonical form (JCS, RFC 8785), over which object
/// integrity proofs are made: keys by their UTF-16 code units, no
/// whitespace, numbers as JavaScript writes them. Throws a [FormatException]
/// for what has none.
String canonicalJson(Object? value) {
  final text = StringBuffer();
  _write(value, text);
  return '$text';
}

void _write(Object? value, StringBuffer text) {
  switch (value) {
    case null || bool():
      text.write(value);
    case num():
      text.write(_number(value));
    case String():
      text.write(jsonEncode(value));
    case List<Object?>():
      text.write('[');
      for (final (i, item) in value.indexed) {
        if (i > 0) {
          text.write(',');
        }
        _write(item, text);
      }
      text.write(']');
    case Map<String, Object?>():
      text.write('{');
      for (final (i, key) in (value.keys.toList()..sort()).indexed) {
        if (i > 0) {
          text.write(',');
        }
        text
          ..write(jsonEncode(key))
          ..write(':');
        _write(value[key], text);
      }
      text.write('}');
    default:
      throw FormatException('No JSON value: ${value.runtimeType}');
  }
}

/// [number] as ECMAScript's `Number.toString` writes it, which Dart's own
/// does but for the `.0` of whole numbers and the sign of zero.
String _number(num number) {
  if (number is int && number.abs() <= _maxExactInteger) {
    return '$number';
  }
  final value = number.toDouble();
  if (!value.isFinite) {
    throw const FormatException('Not a finite number.');
  }
  if (value == 0) {
    return '0';
  }
  final text = '$value';
  return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
}
