import 'dart:convert';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:halkyone_federation/src/activitypub/discovery.dart';
import 'package:halkyone_federation/src/activitypub/documents.dart';
import 'package:halkyone_federation/src/crypto/canonical_json.dart';
import 'package:halkyone_federation/src/crypto/rsa_keys.dart';
import 'package:halkyone_federation/src/net/http_message.dart';
import 'package:halkyone_federation/src/net/transport.dart';
import 'package:halkyone_federation/src/signatures/http_signature.dart';

/// Who a request is signed as.
typedef Signer = ({Uri keyId, RsaKeyPair key});

/// Why a document of another server can't be had.
enum FetchFailure() {
  /// It was there and is gone for good (410).
  gone,

  /// There is none (404).
  notFound,

  /// The other server doesn't hand it out, what it answers isn't one, or
  /// this server mustn't ask it.
  refused,

  /// The other server didn't answer, or not for now.
  unavailable,
}

/// A document of another server can't be had.
final class const FetchException(
  final Uri uri,
  final FetchFailure failure, [
  final String? detail,
]) implements Exception {
  @override
  String toString() =>
      'FetchException: $uri: ${failure.name}'
      '${detail == null ? '' : ' ($detail)'}';
}

/// Asks other servers for documents and hands them activities, signing each
/// request the way the other server understands.
final class FederationClient(final FederationTransport _transport) {
  static const _maxRedirects = 3;

  /// How many servers' ways of signing are remembered.
  static const _maxStyles = 5000;

  /// The servers known to want another style than the first tried.
  final _styles = <String, HttpSignatureStyle>{};

  /// The document at [uri], asked for as [signer]. It is the one its own
  /// server gives for its address: what names itself otherwise is asked for
  /// there, once, and refused where that is another server's. [mayAsk] says
  /// of every address, redirects' too, whether this server asks it.
  Future<Map<String, Object?>> document(
    Uri uri, {
    required Signer signer,
    required Future<bool> Function(Uri uri) mayAsk,
  }) async {
    final asked = uri.removeFragment();
    final (:at, :json) = await _get(asked, signer: signer, mayAsk: mayAsk);
    final id = uriOf(json['id']);
    if (id == at) {
      return json;
    }
    if (id == null || !isSameOrigin(id, at)) {
      throw FetchException(uri, FetchFailure.refused, 'Names itself $id');
    }
    final own = await _get(id, signer: signer, mayAsk: mayAsk);
    if (uriOf(own.json['id']) != id || !isSameOrigin(own.at, id)) {
      throw FetchException(uri, FetchFailure.refused, 'Has no one address');
    }
    return own.json;
  }

  /// The actor [handle] is, by its server's WebFinger.
  Future<Uri> actorOf(
    Handle handle, {
    required Future<bool> Function(Uri uri) mayAsk,
  }) async {
    final uri = Uri.parse('https://${handle.domain}').replace(
      path: '/.well-known/webfinger',
      queryParameters: {
        'resource': 'acct:${handle.username}@${handle.domain}',
      },
    );
    final (:at, :json) = await _get(uri, mayAsk: mayAsk);
    return actorOfWebFinger(json) ??
        (throw FetchException(at, FetchFailure.notFound, 'Names no actor'));
  }

  Future<({Uri at, Map<String, Object?> json})> _get(
    Uri uri, {
    required Future<bool> Function(Uri uri) mayAsk,
    Signer? signer,
  }) async {
    var at = uri;
    for (var redirects = 0; redirects <= _maxRedirects; redirects++) {
      if (!await mayAsk(at)) {
        throw FetchException(at, FetchFailure.refused, 'Not to be asked');
      }
      final request = HttpMessage(
        method: 'GET',
        uri: at,
        headers: {
          'accept': signer == null
              ? '$jrdJson, application/json'
              : '$activityJson, '
                    'application/ld+json; profile="$activityStreamsContext"',
        },
      );
      final HttpAnswer answer;
      try {
        answer = signer == null
            ? await _transport.send(request)
            : await _sendSigned(request, signer);
      } on TransportException catch (error) {
        throw FetchException(
          at,
          error.isRefused ? FetchFailure.refused : FetchFailure.unavailable,
          error.message,
        );
      }
      if (const {301, 302, 303, 307, 308}.contains(answer.status)) {
        final location = Uri.tryParse(answer.headers['location'] ?? '');
        if (location == null) {
          throw FetchException(at, FetchFailure.refused, 'Leads nowhere');
        }
        at = at.resolveUri(location).removeFragment();
        continue;
      }
      return (at: at, json: _json(at, answer, isActivity: signer != null));
    }
    throw FetchException(at, FetchFailure.refused, 'Too many redirects');
  }

  static Map<String, Object?> _json(
    Uri at,
    HttpAnswer answer, {
    required bool isActivity,
  }) {
    if (answer.status != 200) {
      throw FetchException(
        at,
        switch (answer.status) {
          410 => FetchFailure.gone,
          404 => FetchFailure.notFound,
          408 || 429 || >= 500 => FetchFailure.unavailable,
          _ => FetchFailure.refused,
        },
        'Status ${answer.status}',
      );
    }
    final type = answer.headers['content-type'];
    if (isActivity && !isActivityType(type)) {
      throw FetchException(at, FetchFailure.refused, 'Is of type $type');
    }
    try {
      return decodeJsonObject(answer.body);
    } on FormatException catch (error) {
      throw FetchException(at, FetchFailure.refused, error.message);
    }
  }

  /// Hands [activity] to [inbox] as [signer]; the other server's answer.
  /// Throws a [TransportException] where it has none.
  Future<HttpAnswer> deliver(
    Map<String, Object?> activity, {
    required Uri inbox,
    required Signer signer,
  }) => _sendSigned(
    HttpMessage(
      method: 'POST',
      uri: inbox,
      headers: const {'content-type': activityJson, 'accept': activityJson},
      body: Uint8List.fromList(utf8.encode(jsonEncode(activity))),
    ),
    signer,
  );

  /// Sends [request] signed, in the other style too where the first isn't
  /// taken ("double-knocking"): most servers know both by now, some only the
  /// older, and a few want the newer.
  Future<HttpAnswer> _sendSigned(HttpMessage request, Signer signer) async {
    final host = request.authority;
    final first = _styles[host] ?? HttpSignatureStyle.cavage;
    final answer = await _sendAs(first, request, signer);
    if (answer.status != 400 && answer.status != 401) {
      return answer;
    }
    final other = HttpSignatureStyle.values.firstWhere(
      (style) => style != first,
    );
    final second = await _sendAs(other, request, signer);
    if (second.status == 400 || second.status == 401) {
      return answer;
    }
    if (_styles.length >= _maxStyles) {
      _styles.remove(_styles.keys.first);
    }
    _styles[host] = other;
    return second;
  }

  Future<HttpAnswer> _sendAs(
    HttpSignatureStyle style,
    HttpMessage request,
    Signer signer,
  ) => _transport.send(
    signRequest(
      request,
      style: style,
      keyId: signer.keyId,
      key: signer.key,
      now: clock.now(),
    ),
  );
}
