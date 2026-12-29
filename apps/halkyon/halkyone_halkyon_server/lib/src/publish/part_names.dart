import 'dart:math';

// The names in studysets' addresses, `/s/japanese-x7k2` (ADR 0065, D5): what
// the studyset was called, and four random characters, so that nobody hogs
// "japanese" and a name says nothing of where the studyset is.

final _random = Random.secure();

/// What the random part is made of: lower-case letters and digits, without
/// those taken for one another (0 and o, 1, i and l, u and v).
const partNameAlphabet = '23456789abcdefghjkmnpqrstwxyz';

/// The longest the part before the random one is.
const maxPartSlugLength = 50;

/// A name made of [slug], a new one each time.
String newPartName(String slug) {
  final random = [
    for (var i = 0; i < 4; i++)
      partNameAlphabet[_random.nextInt(partNameAlphabet.length)],
  ].join();
  return '$slug-$random';
}

/// What a studyset titled [title] is called in its address: lower-case
/// letters and digits, everything else between them a hyphen, accents
/// dropped; `studyset` for a title without any (`日本語`). The app proposes a
/// published studyset's name likewise (its `slugFrom`).
String partSlugOf(String title) {
  final folded = StringBuffer();
  for (final rune in title.toLowerCase().runes) {
    final char = String.fromCharCode(rune);
    folded.write(_unaccented[char] ?? char);
  }
  final slug = _trimmed(
    folded.toString().replaceAll(RegExp('[^a-z0-9]+'), '-'),
  );
  if (slug.isEmpty) {
    return 'studyset';
  }
  return slug.length <= maxPartSlugLength
      ? slug
      : _trimmed(slug.substring(0, maxPartSlugLength));
}

String _trimmed(String slug) => slug.replaceAll(RegExp(r'^-+|-+$'), '');

/// Latin letters with their accents, as the letters without; German's
/// umlauts and ß as German writes them without.
const _unaccented = {
  'ä': 'ae', 'ö': 'oe', 'ü': 'ue', 'ß': 'ss', //
  'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'å': 'a', 'ā': 'a', //
  'ç': 'c', 'č': 'c', 'ć': 'c', //
  'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e', 'ē': 'e', 'ě': 'e', //
  'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i', 'ī': 'i', //
  'ñ': 'n', 'ń': 'n', 'ň': 'n', //
  'ò': 'o', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ø': 'o', 'ō': 'o', //
  'ù': 'u', 'ú': 'u', 'û': 'u', 'ū': 'u', 'ů': 'u', //
  'ý': 'y', 'ÿ': 'y', 'ž': 'z', 'ź': 'z', 'ż': 'z', //
  'š': 's', 'ś': 's', 'ř': 'r', 'ł': 'l', 'đ': 'd', 'ď': 'd', 'ť': 't', //
  'æ': 'ae', 'œ': 'oe',
};
