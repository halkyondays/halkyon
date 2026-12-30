import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:halkyone_halkyon_server/src/distribution/release_document.dart';
import 'package:halkyone_halkyon_server/src/distribution/studyset_sources.dart';
import 'package:test/test.dart';

ReleasedFile _file(String path, String text) => (
  path: path,
  size: utf8.encode(text).length,
  sha256: '${sha256.convert(utf8.encode(text))}',
);

ReleaseDocument _document({List<ReleasedFile>? files, String notes = ''}) =>
    ReleaseDocument.of(
      ReleaseAbout(
        address: const StudysetAddress('halkyon.example', 'japanese-x7k2'),
        version: 3,
        releasedAt: DateTime.utc(2026, 12, 30, 9),
        notes: notes,
        title: 'Japanese',
        license: 'CC-BY-4.0',
        counts: (studysets: 1, cards: 1, notes: 0, paths: 0, pdfs: 0),
      ),
      files ??
          [
            _file('studyset.json', '{}'),
            _file('cards/a.json', '{"a": 1}'),
          ],
    );

/// [document]'s JSON with what [change] does to it.
String _changed(
  ReleaseDocument document,
  void Function(Map<String, Object?> json) change,
) {
  final json =
      jsonDecode(jsonEncode(document.toJson())) as Map<String, Object?>;
  change(json);
  return jsonEncode(json);
}

void main() {
  group('An address', () {
    test('is read from itself and from its page, whatever its case', () {
      for (final text in [
        'halkyon.li/s/japanese-x7k2',
        ' https://halkyon.li/s/japanese-x7k2/ ',
        'HTTPS://Halkyon.LI/s/Japanese-X7K2?from=feed#top',
      ]) {
        expect(
          '${StudysetAddress.tryParse(text)}',
          'halkyon.li/s/japanese-x7k2',
        );
      }
    });

    test('is nothing else, nor a host that is no domain', () {
      for (final text in [
        '',
        'japanese-x7k2',
        'halkyon.li',
        'halkyon.li/s/',
        'halkyon.li/@ada/japanese',
        'halkyon.li/s/a/b',
        'http://halkyon.li/s/japanese-x7k2',
        'localhost/s/japanese-x7k2',
        '127.0.0.1/s/japanese-x7k2',
        '[::1]/s/japanese-x7k2',
        'halkyon.li:8080/s/japanese-x7k2',
        'ada@halkyon.li/s/japanese-x7k2',
        'halkyon.li/s/../../etc',
        'halkyon.li/s/a%2Fb',
      ]) {
        expect(StudysetAddress.tryParse(text), isNull, reason: text);
      }
    });

    test('is taken from a link only where it looks like Halkyon named it', () {
      expect(
        '${StudysetAddress.linked('https://halkyon.li/s/japanese-x7k2')}',
        'halkyon.li/s/japanese-x7k2',
      );
      for (final link in [
        null,
        'https://news.example/s/a-long-story',
        'https://news.example/s/12345',
        'https://halkyon.li/@ada',
      ]) {
        expect(StudysetAddress.linked(link), isNull, reason: link);
      }
    });

    test('has one identity everywhere, which no random one can be', () {
      final id = const StudysetAddress('halkyon.li', 'japanese-x7k2').id;
      expect(id, const StudysetAddress('halkyon.li', 'japanese-x7k2').id);
      expect(id[14], '5');
      expect(
        id,
        isNot(const StudysetAddress('halkyon.org', 'japanese-x7k2').id),
      );
    });
  });

  group("A release's document", () {
    test('comes back as it was, with the same hash', () {
      final document = _document();
      final read = ReleaseDocument.read(jsonEncode(document.toJson()));
      expect(read.hash, document.hash);
      expect(read.about.title, 'Japanese');
      expect(read.about.releasedAt, DateTime.utc(2026, 12, 30, 9));
      expect(
        [for (final file in read.content) file.path],
        ['cards/a.json', 'studyset.json'],
      );
    });

    test('has the hash sha256sum would give, for good', () {
      // Changing how it is made would make every version pinned so far
      // another one.
      expect(
        _document().hash,
        'sha256:${sha256.convert(utf8.encode([
          for (final file in _document().files) '${file.sha256}  ${file.path}\n',
        ].join()))}',
      );
      expect(
        [for (final file in _document().files) file.path],
        ['cards/a.json', 'release.json', 'studyset.json'],
      );
    });

    test('has another hash for anything else it holds or says', () {
      final hashes = {
        _document().hash,
        _document(notes: 'Two typos.').hash,
        _document(files: [_file('studyset.json', '{ }')]).hash,
        _document(
          files: [
            _file('studyset.json', '{}'),
            _file('cards/b.json', '{"a": 1}'),
          ],
        ).hash,
      };
      expect(hashes, hasLength(4));
    });

    test('is refused where it contradicts itself', () {
      final document = _document();
      final another = _file('cards/a.json', 'another');
      for (final (what, change)
          in <(String, void Function(Map<String, Object?>))>[
            ('the hash', (json) => json['hash'] = 'sha256:${'0' * 64}'),
            ('the format', (json) => json['format'] = 2),
            (
              'what it says',
              (json) => json['about'] = (json['about']! as String).replaceFirst(
                'Japanese',
                'Chinese',
              ),
            ),
            (
              "a file's hash",
              (json) =>
                  ((json['files']! as List<Object?>).first!
                          as Map<String, Object?>)['sha256'] =
                      another.sha256,
            ),
            (
              'the order',
              (json) => json['files'] = [
                ...(json['files']! as List<Object?>).reversed,
              ],
            ),
            (
              'a file twice',
              (json) => json['files'] = [
                (json['files']! as List<Object?>).first,
                ...(json['files']! as List<Object?>),
              ],
            ),
          ]) {
        expect(
          () => ReleaseDocument.read(_changed(document, change)),
          throwsFormatException,
          reason: what,
        );
      }
      expect(() => ReleaseDocument.read('[]'), throwsFormatException);
      expect(() => ReleaseDocument.read('<html>'), throwsFormatException);
    });

    test('names no file outside of the release, nor one by another hash', () {
      for (final path in [
        '../../passwords.yaml',
        '/etc/passwd',
        'cards/../../a.json',
        r'cards\a.json',
        'cards//a.json',
        '.git/config',
        'files/${'0' * 64}',
      ]) {
        final document = _document(
          files: [_file('studyset.json', '{}'), _file(path, 'x')],
        );
        expect(
          () => ReleaseDocument.read(jsonEncode(document.toJson())),
          throwsFormatException,
          reason: path,
        );
      }
    });
  });

  group('The sources', () {
    test('are the own instance of a studyset unless said otherwise', () {
      expect(StudysetSources.from(null).hosts, ['direct']);
      expect(StudysetSources.from(' ').hosts, ['direct']);
      expect(StudysetSources.from('OFF').hosts, isEmpty);
      expect(
        StudysetSources.from('Index.halky.one, direct').hosts,
        ['index.halky.one', 'direct'],
      );
    });

    test('refuse what is no domain', () {
      for (final value in [
        'on',
        'https://index.halky.one',
        'index.halky.one/x',
        'localhost',
        'direct,,index.halky.one',
        'index.halky.one:8080',
      ]) {
        expect(
          () => StudysetSources.from(value),
          throwsStateError,
          reason: value,
        );
      }
    });
  });
}
