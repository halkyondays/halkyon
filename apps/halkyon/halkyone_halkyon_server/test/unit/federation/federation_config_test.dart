import 'dart:convert';

import 'package:halkyone_halkyon_server/src/federation/federation_config.dart';
import 'package:halkyone_halkyon_server/src/federation/public_studysets.dart';
import 'package:test/test.dart';

void main() {
  test('an instance federates only where its operator says so', () {
    expect(federationFrom(null), isFalse);
    expect(federationFrom(''), isFalse);
    expect(federationFrom('off'), isFalse);
    expect(federationFrom(' ON '), isTrue);
    expect(() => federationFrom('yes'), throwsStateError);
  });

  group('A description without its formatting', () {
    String rich(List<String> lines) => jsonEncode({
      'formatVersion': 1,
      'editor': {
        'document': {
          'type': 'page',
          'children': [
            for (final line in lines)
              {
                'type': 'paragraph',
                'data': {
                  'delta': [
                    {'insert': line},
                  ],
                },
              },
          ],
        },
      },
    });

    test('is a line a block', () {
      expect(plainDescription(rich(['One', '', 'Two'])), 'One\nTwo');
    });

    test('is empty for none, and for what is no rich text', () {
      expect(plainDescription(null), '');
      expect(plainDescription('{'), '');
      expect(plainDescription('[]'), '');
      expect(plainDescription('{"editor": 3}'), '');
    });

    test('is cut where it is long, never within a character', () {
      expect(plainDescription(rich(['abcdef']), longest: 4), 'abc…');
      expect(plainDescription(rich(['🦆' * 10]), longest: 4), '🦆🦆🦆…');
      expect(plainDescription(rich(['🦆' * 4]), longest: 4), '🦆' * 4);
    });
  });
}
