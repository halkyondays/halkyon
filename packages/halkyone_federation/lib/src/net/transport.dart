import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:halkyone_federation/src/net/http_message.dart';
import 'package:halkyone_federation/src/net/public_address.dart';

/// Sends requests to other servers. Tests put a network of their own.
abstract interface class FederationTransport() {
  /// The answer to [request], whatever its status; redirects are not
  /// followed. Throws a [TransportException] where there is none.
  Future<HttpAnswer> send(HttpMessage request);
}

/// A request had no answer: refused, unreachable, too slow or too large.
final class const TransportException(
  final String message, {

  /// Whether this server refused to send it at all, which sending it again
  /// won't change.
  final bool isRefused = false,
}) implements Exception {
  @override
  String toString() => 'TransportException: $message';
}

/// A [FederationTransport] over HTTPS on port 443 alone, to public addresses
/// alone. Other servers choose where a federating server connects to, so a
/// host's addresses are looked up and checked ([isPublicAddress]) first, and
/// the connection goes to the very address checked: no second lookup can
/// send it into the server's own network. No proxy, no cookies.
final class SafeTransport({
  /// How the server names itself to others, such as
  /// `Halkyon/0.42 (+https://halkyon.example)`.
  required final String userAgent,

  /// How long a request may take altogether.
  final Duration timeout = const Duration(seconds: 15),

  /// The largest answer read.
  final int maxAnswerBytes = 1024 * 1024,
}) implements FederationTransport {
  late final HttpClient _client = HttpClient()
    ..userAgent = userAgent
    ..idleTimeout = const Duration(seconds: 15)
    ..maxConnectionsPerHost = 4
    ..findProxy = ((_) => 'DIRECT')
    ..connectionFactory = _connect;

  @override
  Future<HttpAnswer> send(HttpMessage request) async {
    final uri = request.uri;
    if (!uri.isScheme('https') ||
        uri.host.isEmpty ||
        uri.port != 443 ||
        uri.userInfo.isNotEmpty) {
      throw TransportException('Not an HTTPS address: $uri', isRefused: true);
    }
    HttpClientRequest? open;
    try {
      return await (() async {
        final sending = open = await _client.openUrl(request.method, uri)
          ..followRedirects = false;
        request.headers.forEach(sending.headers.set);
        if (request.body.isNotEmpty) {
          sending
            ..contentLength = request.body.length
            ..add(request.body);
        }
        return await _read(await sending.close());
      })().timeout(timeout);
    } on TransportException {
      open?.abort();
      rethrow;
    } on Exception catch (error) {
      open?.abort();
      throw TransportException('$error');
    }
  }

  Future<HttpAnswer> _read(HttpClientResponse response) async {
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in response) {
      bytes.add(chunk);
      if (bytes.length > maxAnswerBytes) {
        throw const TransportException('The answer is too large.');
      }
    }
    final headers = <String, String>{};
    response.headers.forEach(
      (name, values) => headers[name] = values.join(', '),
    );
    return HttpAnswer(
      response.statusCode,
      headers: headers,
      body: bytes.takeBytes(),
    );
  }

  /// Ends every connection.
  void close() => _client.close(force: true);

  static Future<ConnectionTask<Socket>> _connect(
    Uri uri,
    String? proxyHost,
    int? proxyPort,
  ) async {
    final literal = InternetAddress.tryParse(uri.host);
    final addresses = literal == null
        ? await InternetAddress.lookup(uri.host)
        : [literal];
    if (addresses.isEmpty || !addresses.every(isPublicAddress)) {
      throw TransportException(
        '${uri.host} has no public address.',
        isRefused: true,
      );
    }
    ConnectionTask<Socket>? current;
    var isCancelled = false;
    return ConnectionTask.fromSocket(
      () async {
        Object? failure;
        // Each in turn: a host named with an IPv6 address may be reached
        // over IPv4 alone.
        for (final address in addresses) {
          if (isCancelled) {
            break;
          }
          try {
            final task = current = await Socket.startConnect(address, uri.port);
            final socket = await task.socket.timeout(
              const Duration(seconds: 5),
              onTimeout: () {
                task.cancel();
                throw TimeoutException('No connection to $address');
              },
            );
            return await SecureSocket.secure(socket, host: uri.host);
          } on Exception catch (error) {
            failure = error;
          }
        }
        throw TransportException('${failure ?? 'Cancelled.'}');
      }(),
      () {
        isCancelled = true;
        current?.cancel();
      },
    );
  }
}
