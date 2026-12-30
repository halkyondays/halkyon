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

  /// The largest answer read, unpacked.
  final int maxAnswerBytes = 1024 * 1024,
}) implements FederationTransport {
  late final HttpClient _client = HttpClient()
    ..userAgent = userAgent
    ..idleTimeout = const Duration(seconds: 15)
    ..maxConnectionsPerHost = 4
    // Unpacked here, where its size is watched (`_read`).
    ..autoUncompress = false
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
    StreamSubscription<List<int>>? reading;
    var isOver = false;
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
        final response = await sending.close();
        final body = Completer<Uint8List>();
        reading = _read(response, body);
        if (isOver) {
          // Given up while the answer began.
          reading!.cancel().ignore();
        }
        return _answer(response, await body.future);
      })().timeout(timeout);
    } on Exception catch (error) {
      isOver = true;
      // Before the answer began the one ends the connection, after that the
      // other: left alone, a slow server would keep it.
      open?.abort();
      reading?.cancel().ignore();
      if (error is TransportException) {
        rethrow;
      }
      throw TransportException('$error');
    }
  }

  /// Reads [response] into [body], unpacked where it is packed, and stops
  /// where that grows larger than [maxAnswerBytes].
  StreamSubscription<List<int>> _read(
    HttpClientResponse response,
    Completer<Uint8List> body,
  ) {
    final bytes = BytesBuilder(copy: false);
    final isPacked =
        response.headers.value(HttpHeaders.contentEncodingHeader) == 'gzip';
    final unpacking = isPacked
        // Chunk by chunk, each a few dozen KB at most.
        ? gzip.decoder.startChunkedConversion(_Bounded(bytes, maxAnswerBytes))
        : null;
    late final StreamSubscription<List<int>> reading;
    void fail(Object error, [StackTrace? trace]) {
      reading.cancel().ignore();
      if (!body.isCompleted) {
        body.completeError(
          error is TransportException ? error : TransportException('$error'),
          trace,
        );
      }
    }

    return reading = response.listen(
      (chunk) {
        try {
          if (unpacking == null) {
            _Bounded(bytes, maxAnswerBytes).add(chunk);
          } else {
            unpacking.add(chunk);
          }
        } on Exception catch (error, st) {
          fail(error, st);
        }
      },
      onError: fail,
      onDone: () {
        try {
          unpacking?.close();
          if (!body.isCompleted) {
            body.complete(bytes.takeBytes());
          }
        } on Exception catch (error, st) {
          fail(error, st);
        }
      },
      cancelOnError: true,
    );
  }

  static HttpAnswer _answer(HttpClientResponse response, Uint8List body) {
    final headers = <String, String>{};
    response.headers.forEach(
      (name, values) => headers[name] = values.join(', '),
    );
    return HttpAnswer(
      response.statusCode,
      headers: headers,
      body: body,
    );
  }

  /// Ends every connection.
  void close() => _client.close(force: true);

  /// How many handshakes with one address may be under way: Dart can't end
  /// one the other side never finishes, so what hangs must stay few.
  static const _maxHandshakes = 32;

  final _handshakes = <String, int>{};

  /// Whose [address] is, for [_maxHandshakes]: IPv6 gives out networks.
  static String _network(InternetAddress address) =>
      address.type == InternetAddressType.IPv6
      ? address.rawAddress.take(8).join('.')
      : address.address;

  Future<SecureSocket> _secure(
    Socket socket,
    InternetAddress address,
    String host,
  ) async {
    final network = _network(address);
    final underWay = _handshakes[network] ?? 0;
    if (underWay >= _maxHandshakes) {
      socket.destroy();
      throw TransportException('Too many connections to $address hang.');
    }
    _handshakes[network] = underWay + 1;
    final secured = SecureSocket.secure(socket, host: host);
    secured.whenComplete(() {
      final left = _handshakes[network]! - 1;
      left == 0 ? _handshakes.remove(network) : _handshakes[network] = left;
    }).ignore();
    return await secured.timeout(
      const Duration(seconds: 10),
      onTimeout: () {
        // Should it be finished yet, nobody wants it any more.
        secured.then((socket) => socket.destroy()).ignore();
        throw TimeoutException('No handshake with $address');
      },
    );
  }

  Future<ConnectionTask<Socket>> _connect(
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
            return await _secure(socket, address, uri.host);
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

/// Collects what is unpacked, up to a size.
final class const _Bounded(final BytesBuilder _bytes, final int _max)
    implements Sink<List<int>> {
  @override
  void add(List<int> chunk) {
    if (_bytes.length + chunk.length > _max) {
      throw const TransportException('The answer is too large.');
    }
    _bytes.add(chunk);
  }

  @override
  void close() {}
}
