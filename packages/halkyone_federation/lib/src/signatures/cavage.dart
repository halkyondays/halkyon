import 'dart:convert';
import 'dart:io';

import 'package:halkyone_federation/src/crypto/rsa_keys.dart';
import 'package:halkyone_federation/src/net/http_message.dart';
import 'package:halkyone_federation/src/signatures/digests.dart';
import 'package:halkyone_federation/src/signatures/http_signature.dart';

final _parameter = RegExp(r'\s*([a-zA-Z]+)=(?:"([^"]*)"|([0-9]+))\s*(?:,|$)');

/// The draft-cavage-12 signature of [request]; null where it has none that
/// reads, or one of an algorithm the fediverse doesn't use.
HttpSignature? cavageSignatureOf(HttpMessage request) {
  final header = request.headers['signature'];
  if (header == null || request.headers.containsKey('signature-input')) {
    return null;
  }
  final parameters = <String, String>{};
  var at = 0;
  while (at < header.length) {
    final match = _parameter.matchAsPrefix(header, at);
    if (match == null || parameters.containsKey(match[1])) {
      return null;
    }
    parameters[match[1]!] = match[2] ?? match[3]!;
    at = match.end;
  }
  final keyId = parameters['keyId'];
  final signature = parameters['signature'];
  // `hs2019` leaves the algorithm to the key, which here is RSA's.
  final algorithm = parameters['algorithm'] ?? 'hs2019';
  if (keyId == null ||
      signature == null ||
      !const {'hs2019', 'rsa-sha256'}.contains(algorithm)) {
    return null;
  }
  final names = (parameters['headers'] ?? 'date').toLowerCase().split(' ');
  final base = cavageBase(
    request,
    names,
    created: parameters['created'],
    expires: parameters['expires'],
  );
  if (base == null || names.toSet().length != names.length) {
    return null;
  }
  try {
    return HttpSignature(
      style: HttpSignatureStyle.cavage,
      keyId: keyId,
      covered: names.toSet(),
      base: base,
      signature: base64.decode(signature),
      created: names.contains('(created)')
          ? momentOf(parameters['created'])
          : names.contains('date')
          ? HttpDate.parse(request.headers['date']!)
          : null,
      expires: momentOf(parameters['expires']),
    );
  } on Exception {
    return null;
  }
}

/// The text a signature over [names] of [request] is made of; null where
/// the request lacks one of them.
String? cavageBase(
  HttpMessage request,
  List<String> names, {
  String? created,
  String? expires,
}) {
  final lines = <String>[];
  for (final name in names) {
    final value = switch (name) {
      '(request-target)' => '${request.method.toLowerCase()} ${request.target}',
      '(created)' => created,
      '(expires)' => expires,
      _ => request.headers[name]?.trim(),
    };
    if (value == null) {
      return null;
    }
    lines.add('$name: $value');
  }
  return lines.join('\n');
}

/// What a signature over [covered] leaves open of [request] that it must
/// not; null for nothing.
String? missingFromCavage(HttpMessage request, Set<String> covered) {
  if (!covered.contains('(request-target)')) {
    return 'the method and path';
  }
  if (!covered.contains('host')) {
    return 'the host';
  }
  if (request.headers['host']?.trim().toLowerCase() != request.authority) {
    return "this server's host";
  }
  if (request.method == 'POST' && !covered.contains('digest')) {
    return 'the body';
  }
  return null;
}

/// [request], which has its `host` and `date`, signed as draft-cavage-12.
HttpMessage signCavage(
  HttpMessage request, {
  required Uri keyId,
  required RsaKeyPair key,
}) {
  final hasBody = request.method == 'POST';
  final digested = hasBody
      ? request.withHeaders({'digest': digestOf(request.body)})
      : request;
  final names = [
    '(request-target)',
    'host',
    'date',
    if (hasBody) ...['digest', 'content-type'],
  ];
  final signature = key.sign(utf8.encode(cavageBase(digested, names)!));
  return digested.withHeaders({
    'signature':
        'keyId="$keyId",algorithm="rsa-sha256",headers="${names.join(' ')}",'
        'signature="${base64.encode(signature)}"',
  });
}

/// The moment [seconds] after 1970; null for none, and for what is no
/// number, or too large to be a moment.
DateTime? momentOf(String? seconds) {
  final value = int.tryParse(seconds ?? '');
  return value == null || value < 0 || value > 253402300799
      ? null
      : DateTime.fromMillisecondsSinceEpoch(value * 1000, isUtc: true);
}
