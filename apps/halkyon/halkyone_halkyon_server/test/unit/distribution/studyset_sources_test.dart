import 'package:halkyone_halkyon_server/src/distribution/studyset_sources.dart';
import 'package:test/test.dart';

void main() {
  test('Studysets come from their own instance unless said otherwise', () {
    expect(StudysetSources.from(null).hosts, ['direct']);
    expect(StudysetSources.from(' ').hosts, ['direct']);
    expect(StudysetSources.from('OFF').hosts, isEmpty);
    expect(
      StudysetSources.from('Index.halky.one, direct').hosts,
      ['index.halky.one', 'direct'],
    );
  });

  test('What is no domain is refused', () {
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

  test('What is kept has a limit, which an operator says in gigabytes', () {
    for (final none in [null, '', ' ']) {
      expect(
        StudysetSources.from(null, keptGb: none).maxKeptBytes,
        StudysetSources.defaultMaxKeptBytes,
      );
    }
    expect(StudysetSources.from(null, keptGb: '2').maxKeptBytes, 2147483648);
    for (final wrong in ['0', '-1', '1.5', '10 GB', 'off']) {
      expect(
        () => StudysetSources.from(null, keptGb: wrong),
        throwsStateError,
        reason: wrong,
      );
    }
  });

  test("Nobody's word on hashes is taken unless the operator names an index "
      'with its key', () {
    const key = 'z6MkhaXgBZDvotDkL5257faiztiGiC2QtKLGpbnnEGta2doK';
    for (final none in [null, '', ' ', 'off']) {
      expect(StudysetSources.from(null, sums: none).sums, isNull);
    }
    final sources = StudysetSources.from(
      'index.halky.one,direct',
      sums: 'sums.example+$key',
    );
    expect('${sources.sums}', 'sums.example+$key');
    expect(sources.indexes, {'index.halky.one', 'sums.example'});
    expect(StudysetSources.from(null).indexes, isEmpty);
    expect(sources.searched, 'index.halky.one');
    expect(StudysetSources.from(null).searched, isNull);
    expect(
      StudysetSources.from(null, sums: 'sums.example+$key').searched,
      'sums.example',
    );
    expect(
      StudysetSources.from('off', sums: 'sums.example+$key').searched,
      isNull,
    );
    for (final wrong in ['on', 'sums.example', 'sums.example+x', key]) {
      expect(
        () => StudysetSources.from(null, sums: wrong),
        throwsStateError,
        reason: wrong,
      );
    }
  });
}
