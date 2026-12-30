import 'dart:convert';

import 'package:halkyone_federation/halkyone_federation.dart';
import 'package:halkyone_federation/testing.dart';
import 'package:halkyone_halkyon_distribution/halkyone_halkyon_distribution.dart';
import 'package:test/test.dart';

void main() {
  const listed = {
    'address': 'other.example/s/nihongo-ab23',
    'title': 'Nihongo',
    'author': {'address': 'emi@other.example', 'name': 'Emi'},
    'version': 2,
    'releasedAt': '2026-12-02T00:00:00.000Z',
    'frontLanguage': 'ja',
    'license': 'CC-BY-4.0',
    'counts': {'studysets': 1, 'cards': 3, 'notes': 0, 'paths': 0, 'pdfs': 0},
  };

  test('a studyset survives the round trip', () {
    expect(ListedStudyset.read(listed)!.toJson(), listed);
  });

  test('what lists no studyset is none', () {
    for (final other in <Object?>[
      null,
      'Nihongo',
      {...listed, 'address': 'nowhere'},
      {...listed, 'version': 0},
      {...listed, 'releasedAt': 'soon'},
      {...listed, 'title': 'x' * 501},
      {...listed, 'counts': const <String, Object?>{}},
      {...listed, 'counts': 1},
      {...listed}..remove('author'),
    ]) {
      expect(ListedStudyset.read(other), isNull, reason: '$other');
    }
  });

  group('An index', () {
    late TestNetwork network;
    late Object? answer;
    late int status;

    setUp(() {
      status = 200;
      network = TestNetwork()
        ..hosts['index.example'] = (_) async => HttpAnswer(
          status,
          body: utf8.encode(jsonEncode(answer)),
        );
    });

    Future<({List<ListedStudyset> studysets, int? next})> search({
      int offset = 0,
    }) => searchIndex(
      network,
      'index.example',
      const {'q': 'a & b'},
      offset: offset,
    );

    test('is asked for what is looked for, page by page', () async {
      answer = {
        'total': 3,
        'studysets': [
          listed,
          {'address': 'broken'},
        ],
      };
      final first = await search();
      expect(first.studysets.single.title, 'Nihongo');
      expect(first.next, 2);
      expect(network.sent.last.uri.queryParameters, {'q': 'a & b'});

      answer = {
        'total': 3,
        'studysets': [listed],
      };
      expect((await search(offset: 2)).next, isNull);
      expect(network.sent.last.uri.queryParameters['offset'], '2');
    });

    test('that names more without giving any ends there', () async {
      answer = {'total': 9, 'studysets': const <Object?>[]};
      expect((await search()).next, isNull);
    });

    test('that answers something else is none', () async {
      answer = 'Hello';
      await expectLater(
        search(),
        throwsA(
          isA<SourceException>()
              .having((it) => it.failure, 'failure', SourceFailure.unreadable)
              .having((it) => '$it', 'text', isNot(contains('a & b'))),
        ),
      );
      status = 503;
      await expectLater(
        search(),
        throwsA(
          isA<SourceException>().having(
            (it) => it.failure,
            'failure',
            SourceFailure.unavailable,
          ),
        ),
      );
    });
  });
}
