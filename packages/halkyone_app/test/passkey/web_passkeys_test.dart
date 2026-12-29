import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/src/passkey/web_passkeys.dart';
import 'package:halkyone_passkey_page/hand_off.dart';

/// A web app's passkeys (ADR 0088, D4): the browser asked by the page itself,
/// and only where the browser would let the page ask for the instance's.
void main() {
  final instance = Uri.parse('https://halkyon.li/');
  final prf = Uint8List.fromList(List.filled(32, 7));
  final response = jsonEncode({
    'id': 'AQI',
    'rawId': 'AQI',
    'type': 'public-key',
    'response': {'clientDataJSON': 'e30'},
    'clientExtensionResults': {
      'prf': {
        'results': {'first': toBase64Url(prf)},
      },
    },
  });

  late List<(HandOffKind, Map<String, Object?>)> asked;
  setUp(() => asked = []);

  WebPasskeys passkeys({
    String page = 'https://app.halkyon.li/#/library',
    bool inBrowser = true,
    HandBack? handBack,
  }) => WebPasskeys(
    instance: instance,
    page: Uri.parse(page),
    inBrowser: inBrowser,
    ask: (kind, options) async {
      asked.add((kind, options));
      return handBack ?? HandBackAnswer(response);
    },
  );

  test("are there on the instance's subdomain and on its own host", () async {
    expect(await passkeys().supported(), isTrue);
    expect(
      await passkeys(page: 'https://halkyon.li/app/').supported(),
      isTrue,
    );
  });

  for (final (why, page, inBrowser) in [
    ('on another domain', 'https://app.example.org/', true),
    (
      "on a domain that only ends like the instance's",
      'https://evilhalkyon.li/',
      true,
    ),
    ('where the browser has none', 'https://app.halkyon.li/', false),
  ]) {
    test('are not there $why, and the browser is never asked', () async {
      final none = passkeys(page: page, inBrowser: inBrowser);

      expect(await none.supported(), isFalse);
      for (final ask in [none.create, none.get]) {
        await expectLater(
          ask('{}'),
          throwsA(
            isA<PasskeyRefused>().having(
              (refused) => refused.reason,
              'reason',
              PasskeyRefusal.unsupported,
            ),
          ),
        );
      }
      expect(asked, isEmpty);
    });
  }

  test(
    "hand the browser the server's options, for making and asking",
    () async {
      await passkeys().create('{"challenge":"AQ"}');
      await passkeys().get('{"challenge":"Ag"}');

      expect(asked.map((ask) => ask.$1), [HandOffKind.create, HandOffKind.get]);
      expect(asked.map((ask) => ask.$2['challenge']), ['AQ', 'Ag']);
    },
  );

  test('keep the PRF output out of what is sent on', () async {
    final answer = await passkeys().get('{"challenge":"AQ"}');

    expect(answer.id, [1, 2]);
    expect(answer.prf, prf);
    expect(answer.responseJson, isNot(contains(toBase64Url(prf))));
  });

  for (final reason in HandBackRefusal.values) {
    test('say why there is none: ${reason.name}', () async {
      await expectLater(
        passkeys(handBack: HandBackRefused(reason, 'why')).get('{}'),
        throwsA(
          isA<PasskeyRefused>()
              .having((refused) => refused.reason.name, 'reason', reason.name)
              .having((refused) => refused.message, 'message', 'why'),
        ),
      );
    });
  }
}
