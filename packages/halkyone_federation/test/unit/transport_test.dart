import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:halkyone_federation/halkyone_federation.dart';
import 'package:test/test.dart';

/// Takes what a [SafeTransport] asks of any host to a server of the test's
/// own: only public addresses are reached otherwise, over TLS.
final class _ToTest(
  final HttpClient _client,
  final int _port,
) implements HttpClient {
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) => _client.openUrl(
    method,
    url.replace(scheme: 'http', host: '127.0.0.1', port: _port),
  );

  @override
  set autoUncompress(bool value) => _client.autoUncompress = value;

  @override
  void close({bool force = false}) => _client.close(force: force);

  // What else is set on it is of no matter here.
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  late ServerSocket server;
  late SafeTransport transport;

  /// What the server says once asked.
  late void Function(Socket socket) answer;

  /// Done once the transport ended the connection.
  late Completer<void> ended;

  setUp(() async {
    ended = Completer();
    server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0)
      ..listen((socket) {
        socket.done.ignore();
        socket.listen(
          // A request each, as they are short.
          (_) => answer(socket),
          onError: (_) {},
          onDone: () {
            if (!ended.isCompleted) {
              ended.complete();
            }
            socket.destroy();
          },
        );
      });
    HttpOverrides.global = _Network(server.port);
    transport = SafeTransport(
      userAgent: 'test',
      timeout: const Duration(milliseconds: 500),
      maxAnswerBytes: 100000,
    );
  });

  tearDown(() async {
    HttpOverrides.global = null;
    transport.close();
    await server.close();
  });

  Future<HttpAnswer> ask() => transport.send(
    HttpMessage(method: 'GET', uri: Uri.parse('https://other.example/')),
  );

  void say(Socket socket, List<int> body, {bool isPacked = false}) => socket
    ..write(
      'HTTP/1.1 200 OK\r\ncontent-length: ${body.length}\r\n'
      '${isPacked ? 'content-encoding: gzip\r\n' : ''}\r\n',
    )
    ..add(body);

  test('an answer is read, packed or not', () async {
    for (final isPacked in [false, true]) {
      final text = 'Hello ' * 10000;
      final bytes = utf8.encode(text);
      answer = (socket) => say(
        socket,
        isPacked ? gzip.encode(bytes) : bytes,
        isPacked: isPacked,
      );
      expect(utf8.decode((await ask()).body), text);
    }
  });

  test('one that is large once unpacked is refused', () async {
    answer = (socket) =>
        say(socket, gzip.encode(List.filled(50000000, 0)), isPacked: true);
    await expectLater(ask(), throwsA(isA<TransportException>()));
    await ended.future.timeout(const Duration(seconds: 5));
  });

  test('one that says it is packed and is not is refused', () async {
    answer = (socket) => say(socket, utf8.encode('Hello'), isPacked: true);
    await expectLater(ask(), throwsA(isA<TransportException>()));
  });

  test('a server that never finishes does not keep the connection', () async {
    for (final head in [
      // Nothing at all, and the beginning of an answer.
      '',
      'HTTP/1.1 200 OK\r\ncontent-length: 100\r\n\r\nHel',
    ]) {
      ended = Completer();
      answer = (socket) => socket.write(head);
      await expectLater(ask(), throwsA(isA<TransportException>()));
      await ended.future.timeout(const Duration(seconds: 5));
    }
  });
}

final class _Network(final int _port) extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      _ToTest(super.createHttpClient(context), _port);
}
