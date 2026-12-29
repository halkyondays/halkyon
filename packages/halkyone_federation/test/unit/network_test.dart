import 'dart:io';

import 'package:halkyone_federation/halkyone_federation.dart';
import 'package:test/test.dart';

void main() {
  group('Addresses anybody reaches', () {
    for (final (address, expected) in [
      ('1.1.1.1', true),
      ('172.15.0.1', true),
      ('172.32.0.1', true),
      ('100.63.0.1', true),
      ('2606:4700:4700::1111', true),
      ('::ffff:1.1.1.1', true),
      ('0.0.0.0', false),
      ('10.1.2.3', false),
      ('100.64.0.1', false),
      ('127.0.0.1', false),
      ('169.254.169.254', false),
      ('172.16.0.1', false),
      ('172.31.255.255', false),
      ('192.0.2.1', false),
      ('192.168.1.1', false),
      ('198.19.0.1', false),
      ('224.0.0.1', false),
      ('255.255.255.255', false),
      ('::', false),
      ('::1', false),
      ('::ffff:127.0.0.1', false),
      ('::ffff:192.168.1.1', false),
      ('64:ff9b::10.0.0.1', false),
      ('2002:7f00:1::1', false),
      ('2001:db8::1', false),
      ('2001::1', false),
      ('3fff::1', false),
      ('fc00::1', false),
      ('fe80::1', false),
      ('ff02::1', false),
    ]) {
      test('$address: ${expected ? 'yes' : 'no'}', () {
        expect(isPublicAddress(InternetAddress(address)), expected);
      });
    }
  });

  group('Requests that never leave', () {
    late HttpServer server;
    var asked = 0;

    setUp(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      asked = 0;
      server.listen((request) {
        asked++;
        request.response.close().ignore();
      });
    });

    tearDown(() => server.close(force: true));

    final transport = SafeTransport(userAgent: 'test');
    tearDownAll(transport.close);

    test('to this machine, whatever it is called', () async {
      for (final uri in [
        'http://127.0.0.1:${server.port}/',
        'https://127.0.0.1:${server.port}/',
        'https://127.0.0.1/',
        'https://[::1]/',
        'https://localhost/',
        'https://2130706433/',
        'https://user@example.org/',
        'http://example.org/',
        'https://example.org:8443/',
        'file:///etc/passwd',
      ]) {
        await expectLater(
          transport.send(HttpMessage(method: 'GET', uri: Uri.parse(uri))),
          throwsA(isA<TransportException>()),
          reason: uri,
        );
      }
      expect(asked, 0);
    });
  });

  test('RSA keys come back out of their PEM', () async {
    final keys = await RsaKeyPair.generate();
    final again = RsaKeyPair.fromPem(keys.toPem());
    expect(again.toPem(), keys.toPem());
    final signature = keys.sign(utf8Bytes);
    expect(
      RsaPublicKey.fromPem(again.publicKey.toPem())
          .verify(utf8Bytes, signature),
      isTrue,
    );
    for (final broken in [
      '',
      'x',
      keys.toPem(),
      '-----BEGIN PUBLIC KEY-----',
    ]) {
      expect(() => RsaPublicKey.fromPem(broken), throwsFormatException);
    }
  });
}

final utf8Bytes = InternetAddress('1.2.3.4').rawAddress;
