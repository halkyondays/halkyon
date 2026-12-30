import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:halkyone_federation/halkyone_federation.dart';
import 'package:halkyone_halkyon_distribution/halkyone_halkyon_distribution.dart';
import 'package:halkyone_halkyon_index/src/index_page.dart';
import 'package:halkyone_halkyon_index/src/studyset_index.dart';
import 'package:halkyone_halkyon_index/src/studyset_search.dart';

/// What an index answers over HTTP, to anybody, without asking who they are
/// or noting what they asked:
///
///   /studysets/v1/…                    releases, as an instance does
///   `/sums/v1/<address>/<version>`     a release's hash, signed
///   /search/v1?q=…                     what is found, as JSON
///   /key                               the key it signs with, for settings
///   /                                  the search, as a page
///   /healthz                           whether it runs
final class IndexServer(
  final StudysetIndex index,
  final Ed25519KeyPair _keys, {
  void Function(String message)? log,
}) {
  /// What others trust this index by.
  final IndexKey key = IndexKey(index.host, _keys.multikey);

  final void Function(String message) _log = log ?? ((_) {});

  /// The answer to [request].
  Future<HttpAnswer> handle(HttpMessage request) async {
    if (request.method != 'GET' && request.method != 'HEAD') {
      return HttpAnswer(405, headers: {'allow': 'GET, HEAD'});
    }
    try {
      return await _answer(request);
    } on BlockedException {
      return HttpAnswer(451, headers: _headers());
    } on IndexBusyException catch (busy) {
      return HttpAnswer(
        busy.retryAfter > const Duration(seconds: 10) ? 429 : 503,
        headers: {
          ..._headers(isKept: false),
          'retry-after': '${busy.retryAfter.inSeconds + 1}',
        },
      );
    } on SourceException catch (error) {
      return HttpAnswer(
        switch (error.failure) {
          SourceFailure.notFound || SourceFailure.unreadable => 404,
          SourceFailure.changed => 409,
          SourceFailure.unavailable => 502,
        },
        headers: _headers(isKept: error.failure == SourceFailure.notFound),
      );
    } on FormatException {
      // An address that can't be read, percent-encoding and all.
      return HttpAnswer(404, headers: _headers());
    }
  }

  Future<HttpAnswer> _answer(HttpMessage request) async {
    final uri = request.uri;
    switch (uri.pathSegments) {
      case [] || ['']:
        final typed = (uri.queryParameters['q'] ?? '').trim();
        final query = StudysetQuery.of(uri.queryParameters);
        return HttpAnswer(
          200,
          headers: {
            ..._headers(),
            'content-type': 'text/html; charset=utf-8',
            'content-security-policy':
                "default-src 'none'; style-src 'unsafe-inline'; "
                "form-action 'self'; frame-ancestors 'none'; base-uri 'none'",
            'vary': 'accept-language',
          },
          body: utf8.encode(
            indexPage(
              typed: typed.length > maxSearchLength
                  ? typed.substring(0, maxSearchLength)
                  : typed,
              query: query,
              found: index.search(query),
              key: '$key',
              acceptLanguage: request.headers['accept-language'],
            ),
          ),
        );
      case ['healthz']:
        return _text('ok');
      case ['key']:
        return _text('$key');
      case ['robots.txt']:
        return _text('User-agent: *\nDisallow: /');
      case ['search', 'v1']:
        final found = index.search(StudysetQuery.of(uri.queryParameters));
        return _json({
          'format': releaseFormat,
          'total': found.total,
          'studysets': [for (final each in found.studysets) each.toJson()],
        });
      case ['sums', 'v1', final host, 's', final name, final number]:
        final version = int.tryParse(number);
        if (version == null) {
          return _none();
        }
        final address = _address(host, name);
        final sum = await ReleaseSum.sign(
          index: index.host,
          keys: _keys,
          address: address,
          version: version,
          hash: await index.hash(address, version),
        );
        return _json(sum.toJson(), isForGood: true);
      case ['studysets', 'v1', final host, 's', final name, ...final path]:
        return await _release(_address(host, name), path);
      default:
        return _none();
    }
  }

  static StudysetAddress _address(String host, String name) {
    final address = StudysetAddress.tryParse('$host/s/$name');
    return address != null && address.host == host.toLowerCase()
        ? address
        : throw const FormatException('No address');
  }

  /// As an instance answers for a studyset published on it
  /// (`release_document.dart`).
  Future<HttpAnswer> _release(
    StudysetAddress address,
    List<String> path,
  ) async {
    if (path.isEmpty) {
      return _json((await index.listing(address)).toJson());
    }
    final version = int.tryParse(path.first);
    if (version == null || version < 1) {
      return _none();
    }
    switch (path.sublist(1)) {
      case []:
        return _json(
          (await index.document(address, version)).toJson(),
          isForGood: true,
        );
      case ['bundles', final each]:
        final number = int.tryParse(each);
        final bundle = number == null
            ? null
            : await index.bundle(address, version, number);
        return bundle == null
            ? _none()
            : HttpAnswer(
                200,
                headers: {
                  ..._headers(isForGood: true),
                  'content-type': 'application/json; charset=utf-8',
                },
                body: utf8.encode(bundleOf(bundle)),
              );
      case ['files', final sha256] when isSha256(sha256):
        final bytes = await index.file(address, version, sha256);
        return bytes == null
            ? _none()
            : HttpAnswer(
                200,
                headers: {
                  ..._headers(isForGood: true),
                  // Strangers' files, on the index's own domain: nothing to
                  // be shown.
                  'content-type': 'application/octet-stream',
                  'content-disposition': 'attachment',
                },
                body: bytes,
              );
      default:
        return _none();
    }
  }

  static HttpAnswer _none() => HttpAnswer(404, headers: _headers());

  static HttpAnswer _text(String text) => HttpAnswer(
    200,
    headers: {..._headers(), 'content-type': 'text/plain; charset=utf-8'},
    body: utf8.encode('$text\n'),
  );

  static HttpAnswer _json(Object? json, {bool isForGood = false}) =>
      HttpAnswer.json(
        json,
        contentType: 'application/json; charset=utf-8',
        headers: _headers(isForGood: isForGood),
      );

  static Map<String, String> _headers({
    bool isKept = true,
    bool isForGood = false,
  }) => {
    // What is of one version never changes, but an operator may remove it.
    'cache-control': !isKept
        ? 'no-store'
        : 'public, max-age=${isForGood ? 86400 : 60}',
    'content-security-policy': "default-src 'none'",
    'referrer-policy': 'no-referrer',
    'x-content-type-options': 'nosniff',
  };

  /// Answers on [port], at every address of this machine, until the server
  /// returned is closed.
  Future<HttpServer> serve(int port) async {
    final server = await HttpServer.bind(InternetAddress.anyIPv4, port)
      ..serverHeader = null
      ..autoCompress = false
      ..idleTimeout = const Duration(minutes: 1);
    server.defaultResponseHeaders.clear();
    server.listen((request) => unawaited(_respond(request)));
    return server;
  }

  Future<void> _respond(HttpRequest request) async {
    HttpAnswer answer;
    try {
      answer = await handle(
        HttpMessage(
          method: request.method,
          uri: request.uri,
          headers: {
            'accept-language': ?request.headers.value('accept-language'),
          },
        ),
      );
    } on Object catch (error, st) {
      // Not what was asked: only the address of a studyset is ever in it.
      _log('Failed: $error\n$st');
      answer = HttpAnswer(500);
    }
    try {
      final response = request.response..statusCode = answer.status;
      answer.headers.forEach(response.headers.set);
      response.contentLength = answer.body.length;
      if (request.method != 'HEAD') {
        response.add(Uint8List.sublistView(answer.body));
      }
      await response.close();
    } on Exception {
      // Whoever asked has gone.
    }
  }
}
