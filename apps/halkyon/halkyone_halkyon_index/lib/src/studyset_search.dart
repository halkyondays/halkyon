import 'package:halkyone_halkyon_distribution/halkyone_halkyon_distribution.dart';

/// How many studysets a page of a search has.
const searchPageSize = 30;

/// The longest a search is, in characters.
const maxSearchLength = 200;

/// What somebody looks for. As in Halkyon's Explore, studysets are found by
/// fit, never by how many learn them (ADR 0005, rule 8).
final class const StudysetQuery({
  /// Every one of which a studyset's title, author or address has.
  final List<String> words = const [],

  /// A primary language takes its regional ones too: `ja` finds `ja-JP`.
  final String front = '',
  final String back = '',

  /// What it has some of.
  final Set<String> kinds = const {},
  final String license = '',

  /// Whether its licence lets one pass on a changed one, and sell it.
  final bool isAdaptable = false,
  final bool isCommercial = false,
  final int offset = 0,
}) {
  /// As a request asks for it: `q`, the languages `front` and `back`,
  /// `with` (`cards,notes,paths,pdfs`), `license`, `adaptable=1`,
  /// `commercial=1` and `offset`.
  factory of(Map<String, String> parameters) {
    String text(String name) => (parameters[name] ?? '').trim();
    final words = text('q');
    return StudysetQuery(
      words: fold(
        words.length > maxSearchLength
            ? words.substring(0, maxSearchLength)
            : words,
      ).split(RegExp(r'\s+')).where((word) => word.isNotEmpty).toList(),
      front: text('front').toLowerCase(),
      back: text('back').toLowerCase(),
      kinds: {
        for (final kind in text('with').split(','))
          if (kind.trim().isNotEmpty) kind.trim(),
      },
      license: text('license').toUpperCase(),
      isAdaptable: text('adaptable') == '1',
      isCommercial: text('commercial') == '1',
      offset: (int.tryParse(text('offset')) ?? 0).clamp(0, 1 << 31),
    );
  }
}

/// [text] as searches compare it.
String fold(String text) => text.toLowerCase();

/// A studyset as a search finds it.
final class FoundStudyset({
  required final ReleaseAbout about,
  required final ({String address, String name}) author,
  required DateTime seenAt,
}) {
  /// When it was released, but no later than it was first seen here: an
  /// instance that says 2099 isn't listed first until then.
  final DateTime listedAt = about.releasedAt.isBefore(seenAt)
      ? about.releasedAt
      : seenAt;

  late final String _text = fold(
    '${about.title}\n${about.secondaryTitle ?? ''}\n${author.name}\n'
    '${author.address}\n${about.address}',
  );

  static bool _speaks(String? language, String wanted) {
    final given = language?.toLowerCase() ?? '';
    return wanted.isEmpty || given == wanted || given.startsWith('$wanted-');
  }

  int _countOf(String kind) => switch (kind) {
    'cards' => about.counts.cards,
    'notes' => about.counts.notes,
    'paths' => about.counts.paths,
    'pdfs' => about.counts.pdfs,
    _ => 0,
  };

  bool answers(StudysetQuery query) {
    final license = about.license.toUpperCase();
    return query.words.every(_text.contains) &&
        _speaks(about.frontLanguage, query.front) &&
        _speaks(about.backLanguage, query.back) &&
        query.kinds.every((kind) => _countOf(kind) > 0) &&
        (query.license.isEmpty || license == query.license) &&
        !(query.isAdaptable && license.contains('-ND-')) &&
        !(query.isCommercial && license.contains('-NC-'));
  }

  Map<String, Object?> toJson() => {
    'address': '${about.address}',
    'title': about.title,
    'secondaryTitle': ?about.secondaryTitle,
    'author': {'address': author.address, 'name': author.name},
    'version': about.version,
    'releasedAt': listedAt.toUtc().toIso8601String(),
    'frontLanguage': ?about.frontLanguage,
    'backLanguage': ?about.backLanguage,
    'license': about.license,
    'counts': {
      'studysets': about.counts.studysets,
      'cards': about.counts.cards,
      'notes': about.counts.notes,
      'paths': about.counts.paths,
      'pdfs': about.counts.pdfs,
    },
  };
}

/// A page of what a search found, and how many there are in all.
typedef SearchPage = ({List<FoundStudyset> studysets, int total});

/// Those of [studysets] answering [query], the newest release first.
SearchPage searchAmong(
  Iterable<FoundStudyset> studysets,
  StudysetQuery query,
) {
  final found =
      [
        for (final studyset in studysets)
          if (studyset.answers(query)) studyset,
      ]..sort((a, b) {
        final byDate = b.listedAt.compareTo(a.listedAt);
        return byDate != 0
            ? byDate
            : '${a.about.address}'.compareTo('${b.about.address}');
      });
  return (
    studysets: found.skip(query.offset).take(searchPageSize).toList(),
    total: found.length,
  );
}
