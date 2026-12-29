import 'dart:convert';
import 'dart:typed_data';

/// An HTTP request, one that came in or one to be sent.
final class HttpMessage({
  /// The method, in capitals.
  required final String method,

  /// The whole address, as the client sees it: behind a proxy, the public
  /// one.
  required final Uri uri,
  Map<String, String> headers = const {},
  Uint8List? body,
}) {
  /// Its [headers] by name, a header sent more than once joined by commas.
  this;

  /// The headers, by their names in lower case.
  final Map<String, String> headers = {
    for (final MapEntry(:key, :value) in headers.entries)
      key.toLowerCase(): value,
  };

  final Uint8List body = body ?? Uint8List(0);

  /// The path with its query, as the request's first line has it.
  String get target =>
      '${uri.path.isEmpty ? '/' : uri.path}'
      '${uri.hasQuery ? '?${uri.query}' : ''}';

  /// The host, with its port unless it is the scheme's own.
  String get authority => authorityOf(uri);

  /// This request with [more] headers, replacing those of the same name.
  HttpMessage withHeaders(Map<String, String> more) => HttpMessage(
    method: method,
    uri: uri,
    headers: {...headers, ...more},
    body: body,
  );
}

/// An answer to an [HttpMessage].
final class HttpAnswer(
  final int status, {
  Map<String, String> headers = const {},
  Uint8List? body,
}) {
  /// An answer of [json], as [contentType].
  factory json(
    Object? json, {
    required String contentType,
    int status = 200,
    Map<String, String> headers = const {},
  }) => HttpAnswer(
    status,
    headers: {...headers, 'content-type': contentType},
    body: utf8.encode(jsonEncode(json)),
  );

  /// The headers, by their names in lower case.
  final Map<String, String> headers = {
    for (final MapEntry(:key, :value) in headers.entries)
      key.toLowerCase(): value,
  };

  final Uint8List body = body ?? Uint8List(0);
}

/// The host of [uri], in lower case, with its port unless it is the scheme's
/// own.
String authorityOf(Uri uri) {
  final host = uri.host.toLowerCase();
  final name = host.contains(':') ? '[$host]' : host;
  return uri.hasPort ? '$name:${uri.port}' : name;
}

/// Whether [a] and [b] are of one server: the same scheme, host and port.
/// A server speaks for what is on its own origin alone.
bool isSameOrigin(Uri a, Uri b) =>
    a.scheme == b.scheme && authorityOf(a) == authorityOf(b);
