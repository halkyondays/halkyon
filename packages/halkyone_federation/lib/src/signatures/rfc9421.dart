import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_federation/src/crypto/rsa_keys.dart';
import 'package:halkyone_federation/src/net/http_message.dart';
import 'package:halkyone_federation/src/signatures/cavage.dart' show momentOf;
import 'package:halkyone_federation/src/signatures/digests.dart';
import 'package:halkyone_federation/src/signatures/http_signature.dart';

/// The most signatures of one request looked at, so that nobody makes the
/// server check a thousand.
const _maxSignatures = 3;

const _algorithm = 'rsa-v1_5-sha256';

/// The label of the signatures made here.
const _label = 'sig1';

/// What one member of `Signature-Input` says: what is covered, and the
/// parameters, each value as it was written.
typedef SignatureInput = ({
  List<String> components,
  Map<String, String> parameters,
});

/// The RFC 9421 signatures of [request], [_maxSignatures] at most; those
/// that don't read, or name another algorithm than RSA's, left out.
List<HttpSignature> rfc9421SignaturesOf(HttpMessage request) {
  final inputs = signatureInputsOf(request.headers['signature-input'] ?? '');
  final signatures = _signaturesOf(request.headers['signature'] ?? '');
  return [
    for (final MapEntry(key: label, value: input) in inputs.entries.take(
      _maxSignatures,
    ))
      if (signatures[label] case final signature?)
        ?_signature(request, input, signature),
  ];
}

HttpSignature? _signature(
  HttpMessage request,
  SignatureInput input,
  Uint8List signature,
) {
  final (:components, :parameters) = input;
  final keyId = _textOf(parameters['keyid']);
  final algorithm = _textOf(parameters['alg']) ?? _algorithm;
  final base = rfc9421Base(request, input);
  if (keyId == null || algorithm != _algorithm || base == null) {
    return null;
  }
  return HttpSignature(
    style: HttpSignatureStyle.rfc9421,
    keyId: keyId,
    covered: components.toSet(),
    base: base,
    signature: signature,
    created: momentOf(parameters['created']),
    expires: momentOf(parameters['expires']),
  );
}

/// The text a signature with [input] over [request] is made of (section
/// 2.5); null where the request lacks what it covers, or names it twice.
String? rfc9421Base(HttpMessage request, SignatureInput input) {
  if (input.components.toSet().length != input.components.length) {
    return null;
  }
  final base = StringBuffer();
  for (final name in input.components) {
    final value = switch (name) {
      '@method' => request.method,
      '@target-uri' => '${request.uri}',
      '@authority' => request.authority,
      '@scheme' => request.uri.scheme,
      '@request-target' => request.target,
      '@path' => request.uri.path.isEmpty ? '/' : request.uri.path,
      '@query' => '?${request.uri.query}',
      _ => name.startsWith('@') ? null : request.headers[name]?.trim(),
    };
    if (value == null) {
      return null;
    }
    base.write('"$name": $value\n');
  }
  base.write('"@signature-params": ${_serialize(input)}');
  return '$base';
}

String _serialize(SignatureInput input) => [
  '(${input.components.map((name) => '"$name"').join(' ')})',
  for (final MapEntry(:key, :value) in input.parameters.entries) '$key=$value',
].join(';');

/// What a signature over [covered] leaves open of [request] that it must
/// not; null for nothing.
String? missingFromRfc9421(HttpMessage request, Set<String> covered) {
  if (!covered.contains('@method')) {
    return 'the method';
  }
  final coversPath =
      covered.contains('@request-target') ||
      (covered.contains('@path') &&
          (!request.uri.hasQuery || covered.contains('@query')));
  if (!covered.contains('@target-uri') &&
      !(covered.contains('@authority') && coversPath)) {
    return 'the address';
  }
  if (request.method == 'POST' && !covered.contains('content-digest')) {
    return 'the body';
  }
  return null;
}

/// [request] signed as RFC 9421, covering what Mastodon asks for.
HttpMessage signRfc9421(
  HttpMessage request, {
  required Uri keyId,
  required RsaKeyPair key,
  required DateTime now,
}) {
  final hasBody = request.method == 'POST';
  final digested = hasBody
      ? request.withHeaders({'content-digest': contentDigestOf(request.body)})
      : request;
  final input = (
    components: [
      '@method',
      '@target-uri',
      '@authority',
      if (hasBody) ...['content-digest', 'content-type'],
    ],
    parameters: {
      'created': '${now.millisecondsSinceEpoch ~/ 1000}',
      'keyid': '"$keyId"',
      'alg': '"$_algorithm"',
    },
  );
  final signature = key.sign(utf8.encode(rfc9421Base(digested, input)!));
  return digested.withHeaders({
    'signature-input': '$_label=${_serialize(input)}',
    'signature': '$_label=:${base64.encode(signature)}:',
  });
}

/// The text of [value], a quoted string of a structured field; null for
/// anything else.
String? _textOf(String? value) =>
    value != null && value.length >= 2 && value.startsWith('"')
    ? value
          .substring(1, value.length - 1)
          .replaceAllMapped(RegExp(r'\\(.)'), (match) => match[1]!)
    : null;

final _key = RegExp('[a-z*][a-z0-9_.*-]*');
final _string = RegExp(r'"(?:[^"\\]|\\["\\])*"');
final _bareItem = RegExp(
  r'"(?:[^"\\]|\\["\\])*"|:[A-Za-z0-9+/=]*:|\?[01]|-?[0-9][0-9.]*'
  r"|[A-Za-z*][A-Za-z0-9!#$%&'*+.^_`|~:/-]*",
);
final _separator = RegExp(r'[ \t]*,[ \t]*');
final _spaces = RegExp(' +');

/// The members of a `Signature-Input` header, by their labels, in order;
/// none where it doesn't read as a whole. A component with parameters of its
/// own (`"content-type";sf`) makes the header unreadable: nothing in the
/// fediverse sends one, and passing over it would check another text than
/// was signed.
Map<String, SignatureInput> signatureInputsOf(String header) {
  final scanner = _Scanner(header.trim());
  final inputs = <String, SignatureInput>{};
  while (!scanner.isDone) {
    if (inputs.isNotEmpty && scanner.take(_separator) == null) {
      return const {};
    }
    final label = scanner.take(_key);
    if (label == null || scanner.take('=(') == null) {
      return const {};
    }
    final components = <String>[];
    while (scanner.take(')') == null) {
      scanner.take(_spaces);
      if (scanner.take(')') != null) {
        break;
      }
      final component = scanner.take(_string);
      if (component == null) {
        return const {};
      }
      components.add(component.substring(1, component.length - 1));
    }
    final parameters = <String, String>{};
    while (scanner.take(';') != null) {
      scanner.take(_spaces);
      final name = scanner.take(_key);
      final value = scanner.take('=') == null ? null : scanner.take(_bareItem);
      if (name == null || value == null || parameters.containsKey(name)) {
        return const {};
      }
      parameters[name] = value;
    }
    inputs[label] = (components: components, parameters: parameters);
  }
  return inputs;
}

Map<String, Uint8List> _signaturesOf(String header) {
  final scanner = _Scanner(header.trim());
  final signatures = <String, Uint8List>{};
  while (!scanner.isDone) {
    if (signatures.isNotEmpty && scanner.take(_separator) == null) {
      return const {};
    }
    final label = scanner.take(_key);
    final value = scanner.take('=') == null ? null : scanner.take(_bareItem);
    if (label == null || value == null || !value.startsWith(':')) {
      return const {};
    }
    try {
      signatures[label] = base64.decode(value.substring(1, value.length - 1));
    } on FormatException {
      return const {};
    }
  }
  return signatures;
}

final class _Scanner(final String _text) {
  var _at = 0;

  bool get isDone => _at >= _text.length;

  /// What [pattern] matches here, passed over; null where it doesn't.
  String? take(Pattern pattern) {
    final match = pattern.matchAsPrefix(_text, _at);
    if (match == null) {
      return null;
    }
    _at = match.end;
    return match[0];
  }
}
