import 'dart:convert';

import 'package:halkyone_halkyon_server/src/publish/part_names.dart';
import 'package:halkyone_halkyon_server/src/publish/published_parts.dart';
import 'package:test/test.dart';

const _japanese = '00000000-0000-4000-8000-000000000001';
const _grammar = '00000000-0000-4000-8000-000000000002';
const _katakana = '00000000-0000-4000-8000-000000000003';

void main() {
  group("A studyset's name in its address", () {
    test('is what it is called and four characters, none taken for another, '
        'new each time', () {
      final names = {for (var i = 0; i < 200; i++) newPartName('japanese')};
      expect(names.length, greaterThan(190));
      expect(
        names,
        everyElement(matches(RegExp(r'^japanese-[2-9a-hjkmnp-tw-z]{4}$'))),
      );
      expect(names.join(), isNot(contains(RegExp('-[^-]*[01iluov]'))));
    });

    test('has the letters of its title, without accents', () {
      expect(partSlugOf('Grammar'), 'grammar');
      expect(partSlugOf('  Übungen & Größen!  '), 'uebungen-groessen');
      expect(partSlugOf('Kanji (漢字) N5'), 'kanji-n5');
      expect(partSlugOf('日本語'), 'studyset');
      expect(partSlugOf('a' * 80), 'a' * 50);
      expect(partSlugOf('${'a' * 49} b'), 'a' * 49);
    });
  });

  group("A release's studysets", () {
    Map<String, String> release({
      String card = 'つもり',
      String position = 'a1',
      String? kana = 'カタカナ',
      String license = 'CC-BY-4.0',
    }) => {
      'studyset.json': jsonEncode({
        'id': _japanese,
        'payload': {'title': 'Japanese', 'license': license},
      }),
      'cards/1.json': jsonEncode({'front': '日本'}),
      '$_grammar/studyset.json': jsonEncode({
        'id': _grammar,
        'position': position,
        'payload': {'title': 'Grammar'},
      }),
      '$_grammar/cards/2.json': jsonEncode({'front': card}),
      '$_grammar/notes/3.json': jsonEncode({'title': 'Intentions'}),
      '$_grammar/paths/4/path.json': jsonEncode({'title': 'First steps'}),
      '$_grammar/paths/4/steps/5.json': jsonEncode({'kind': 'info'}),
      if (kana != null) ...{
        '$_grammar/$_katakana/studyset.json': jsonEncode({
          'id': _katakana,
          'position': 'a0',
          'payload': {'title': 'Katakana', 'license': 'CC0-1.0'},
        }),
        '$_grammar/$_katakana/cards/6.json': jsonEncode({'front': kana}),
        '$_grammar/$_katakana/pdfs/7.json': jsonEncode({'title': 'A book'}),
      },
      'files.json': jsonEncode({}),
    };

    Map<String, ReleasePart> parts(Map<String, String> release) => {
      for (final part in partsOf(release)) part.text('title')!: part,
    };

    test('each know what they are in, their licence and what they hold with '
        'everything inside them', () {
      final all = parts(release());
      expect(all.keys, ['Japanese', 'Grammar', 'Katakana']);
      expect(all['Japanese']!.parentId, isNull);
      expect(all['Grammar']!.parentId!.uuid, _japanese);
      expect(all['Katakana']!.parentId!.uuid, _grammar);
      expect(all['Grammar']!.license, 'CC-BY-4.0');
      expect(all['Katakana']!.license, 'CC0-1.0');
      (int, int, int, int, int) held(String title) => (
        all[title]!.studysets,
        all[title]!.cards,
        all[title]!.notes,
        all[title]!.paths,
        all[title]!.pdfs,
      );
      expect(held('Japanese'), (3, 3, 1, 1, 1));
      expect(held('Grammar'), (2, 2, 1, 1, 1));
      expect(held('Katakana'), (1, 1, 0, 0, 1));
    });

    /// The titles of those that [later] changes.
    Set<String> changed(Map<String, String> later) {
      final before = parts(release());
      return {
        for (final MapEntry(key: title, value: part) in parts(later).entries)
          if (before[title]?.digest != part.digest) title,
      };
    }

    test('change with what is in them and below them, not with what is beside '
        'or above', () {
      expect(changed(release()), isEmpty);
      expect(changed(release(card: 'はず')), {'Japanese', 'Grammar'});
      expect(changed(release(kana: 'ア')), {'Japanese', 'Grammar', 'Katakana'});
      expect(changed(release(kana: null)), {'Japanese', 'Grammar'});
    });

    test("don't change by being put elsewhere among the others", () {
      expect(changed(release(position: 'a7')), {'Japanese'});
    });

    test('change where the licence they are under does', () {
      expect(changed(release(license: 'CC0-1.0')), {'Japanese', 'Grammar'});
    });
  });
}
