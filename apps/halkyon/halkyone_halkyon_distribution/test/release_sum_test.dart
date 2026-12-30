import 'package:halkyone_federation/halkyone_federation.dart';
import 'package:halkyone_halkyon_distribution/halkyone_halkyon_distribution.dart';
import 'package:test/test.dart';

void main() {
  test(
    "An index's key is read as it is written, and nothing else is",
    () async {
      final keys = await Ed25519KeyPair.generate();
      final text = 'index.example+${keys.multikey}';
      expect('${IndexKey.parse(' $text ')}', text);
      for (final wrong in [
        '',
        'index.example',
        'index.example+',
        'index.example+${keys.multikey}+x',
        'https://index.example+${keys.multikey}',
        'index.example+${keys.multikey.substring(1)}',
        '+${keys.multikey}',
      ]) {
        expect(
          () => IndexKey.parse(wrong),
          throwsFormatException,
          reason: wrong,
        );
      }
    },
  );

  test('A sum is read from its JSON alone', () {
    for (final wrong in ['{}', '[]', 'x', '{"format": 1, "hash": "sha256:"}']) {
      expect(() => ReleaseSum.read(wrong), throwsFormatException);
    }
  });
}
