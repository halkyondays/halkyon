import 'dart:convert';

import 'package:halkyone_federation/halkyone_federation.dart';
import 'package:halkyone_halkyon_distribution/src/release_document.dart';
import 'package:halkyone_halkyon_distribution/src/release_source.dart';

// How an index is searched: `/search/v1` with `q`, the languages `front` and
// `back`, `with` (`cards,notes,paths,pdfs`), `license`, `adaptable=1`,
// `commercial=1` and `offset`, which it answers with a page of what it knows,
// the newest release first.

/// The path an index is searched at.
const searchPath = 'search/v1';

/// The longest text of a studyset in a list that is taken: more is nothing
/// to be shown there.
const _maxText = 500;

/// A studyset as an index lists it. It is the index's word alone: whoever
/// adds the studyset reads what its own instance says.
final class const ListedStudyset({
  required final StudysetAddress address,
  required final String title,
  required final ({String address, String name}) author,
  required final int version,
  required final DateTime releasedAt,
  required final String license,
  required final ReleaseCounts counts,
  final String? secondaryTitle,
  final String? frontLanguage,
  final String? backLanguage,
}) {
  /// What [json] lists; null for anything else.
  static ListedStudyset? read(Object? json) {
    if (json
        case {
              'address': final String at,
              'title': final String title,
              'author': {
                'address': final String author,
                'name': final String name,
              },
              'version': final int version,
              'releasedAt': final String releasedAt,
              'license': final String license,
              'counts': final Object counts,
            } &&
            final Map<String, Object?> all) {
      String? maybe(String name) => switch (all[name]) {
        final String text when text.isNotEmpty && text.length <= _maxText =>
          text,
        _ => null,
      };
      final address = StudysetAddress.tryParse(at);
      final released = DateTime.tryParse(releasedAt);
      if (address != null &&
          released != null &&
          version > 0 &&
          [title, author, name, license].every(
            (text) => text.length <= _maxText,
          )) {
        try {
          return ListedStudyset(
            address: address,
            title: title,
            author: (address: author, name: name),
            version: version,
            releasedAt: released.toUtc(),
            license: license,
            counts: countsFrom(counts),
            secondaryTitle: maybe('secondaryTitle'),
            frontLanguage: maybe('frontLanguage'),
            backLanguage: maybe('backLanguage'),
          );
        } on FormatException {
          return null;
        }
      }
    }
    return null;
  }

  Map<String, Object?> toJson() => {
    'address': '$address',
    'title': title,
    'secondaryTitle': ?secondaryTitle,
    'author': {'address': author.address, 'name': author.name},
    'version': version,
    'releasedAt': releasedAt.toUtc().toIso8601String(),
    'frontLanguage': ?frontLanguage,
    'backLanguage': ?backLanguage,
    'license': license,
    'counts': countsToJson(counts),
  };
}

/// What [index] finds for [query], the parameters above, skipping the first
/// [offset]; and where the next page begins, null for no more. It isn't told
/// who asks. Throws a [SourceException].
Future<({List<ListedStudyset> studysets, int? next})> searchIndex(
  FederationTransport transport,
  String index,
  Map<String, String> query, {
  int offset = 0,
}) async {
  final uri = Uri.https(index, searchPath, {
    ...query,
    if (offset > 0) 'offset': '$offset',
  });
  final body = await askHost(transport, uri);
  try {
    if (jsonDecode(utf8.decode(body)) case {
      'total': final int total,
      'studysets': final List<Object?> listed,
    }) {
      final next = offset + listed.length;
      return (
        studysets: [for (final each in listed) ?ListedStudyset.read(each)],
        next: listed.isEmpty || next >= total ? null : next,
      );
    }
  } on FormatException {
    // As anything else that is no page of a search.
  }
  // Not what was asked for, which isn't said, as it is somebody's search.
  throw SourceException(SourceFailure.unreadable, 'The search of $index');
}
