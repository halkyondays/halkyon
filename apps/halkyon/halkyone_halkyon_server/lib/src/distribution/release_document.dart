import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:halkyone_halkyon_server/src/publish/part_names.dart';
import 'package:serverpod/serverpod.dart' show Uuid;

// How published studysets travel between instances (ADR 0005, stage 5), as
// Go's modules do: whoever has a release, its own instance or another that
// keeps it, answers the same requests, below `/studysets/v1/<address>`:
//
//   (nothing)          its releases (`ReleaseListing`)
//   /<version>          what a release holds (`ReleaseDocument`)
//   /<version>/bundles/<n>   its JSON files, `bundleSize` at a time
//   /<version>/files/<sha256>   one of the files its content names
//
// A release's hash is of its files alone, whoever delivers them and however
// they are bundled, so anybody works it out for themselves.

/// The path every request starts with.
const releasesPath = 'studysets/v1';

/// The one format this instance writes and reads.
const releaseFormat = 1;

/// How many JSON files a bundle holds; the last one, the rest.
const bundleSize = 500;

/// The file among a release's holding its [ReleaseAbout]. It isn't in the
/// release's repository, nor in any bundle: the document carries it.
const aboutPath = 'release.json';

/// Where the files a release's content names are.
const filesFolder = 'files/';

/// The namespace of addresses among name-based UUIDs (RFC 9562).
const _urlNamespace = '6ba7b811-9dad-11d1-80b4-00c04fd430c8';

final _hash = RegExp(r'^[0-9a-f]{64}$');

/// Whether [text] is a SHA-256 in lower-case hex.
bool isSha256(String text) => _hash.hasMatch(text);

/// Where a published studyset is, for good, on whichever instance:
/// `halkyon.li/s/japanese-x7k2` (ADR 0065, D5).
final class StudysetAddress {
  const StudysetAddress(this.host, this.name);

  /// What people paste: the address, or its page's URL; null for anything
  /// else, and for a host that is no domain.
  static StudysetAddress? tryParse(String text) {
    final match = _pattern.firstMatch(text.trim().toLowerCase());
    return match == null ? null : StudysetAddress(match[1]!, match[2]!);
  }

  static final _pattern = RegExp(
    '^(?:https://)?'
    '((?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?[.])+[a-z][a-z0-9-]{0,61}[a-z0-9])'
    r'/s/([a-z0-9][a-z0-9-]{0,99})/?(?:[?#].*)?$',
  );

  /// The studyset [link] leads to, for one that looks like Halkyon's
  /// (`newPartName`): others have pages below `/s/` too; null for none.
  static StudysetAddress? linked(String? link) {
    final address = link == null ? null : tryParse(link);
    return address != null && _halkyons.hasMatch(address.name) ? address : null;
  }

  static final _halkyons = RegExp('-[$partNameAlphabet]{4}\$');

  final String host;
  final String name;

  /// Its page.
  Uri get page => Uri.parse('https://$this');

  /// What it is known as on every instance but its own: always the same for
  /// one address, and nobody else's.
  String get id => const Uuid().v5(_urlNamespace, '$page');

  @override
  String toString() => '$host/s/$name';

  @override
  bool operator ==(Object other) =>
      other is StudysetAddress && '$other' == '$this';

  @override
  int get hashCode => '$this'.hashCode;
}

/// How much of each kind a release holds.
typedef ReleaseCounts = ({
  int studysets,
  int cards,
  int notes,
  int paths,
  int pdfs,
});

Map<String, Object?> _countsToJson(ReleaseCounts counts) => {
  'studysets': counts.studysets,
  'cards': counts.cards,
  'notes': counts.notes,
  'paths': counts.paths,
  'pdfs': counts.pdfs,
};

ReleaseCounts _counts(Object? json) => switch (json) {
  {
    'studysets': final int studysets,
    'cards': final int cards,
    'notes': final int notes,
    'paths': final int paths,
    'pdfs': final int pdfs,
  } =>
    (
      studysets: studysets,
      cards: cards,
      notes: notes,
      paths: paths,
      pdfs: pdfs,
    ),
  _ => throw const FormatException('No counts'),
};

/// The releases of a published studyset, the newest first, and its author
/// as they are now. For a studyset inside a published one, only [within]:
/// a studyset is had whole.
final class ReleaseListing {
  const ReleaseListing({
    required this.address,
    this.within,
    this.author = (address: '', name: ''),
    this.releases = const [],
  });

  /// Reads [text]; throws a [FormatException] for anything else.
  factory ReleaseListing.read(String text) {
    final json = _object(text);
    final address = _address(json['address']);
    if (json['within'] case final Object within) {
      return ReleaseListing(address: address, within: _address(within));
    }
    return switch (json) {
      {
        'author': {
          'address': final String author,
          'name': final String name,
        },
        'releases': final List<Object?> releases,
      } =>
        ReleaseListing(
          address: address,
          author: (address: author, name: name),
          releases: [
            for (final release in releases) ListedRelease._(release),
          ]..sort((a, b) => b.version.compareTo(a.version)),
        ),
      _ => throw const FormatException('No listing of releases'),
    };
  }

  final StudysetAddress address;

  /// The published studyset this one is inside of; null for that one.
  final StudysetAddress? within;

  /// Its author's address (`ada@halkyon.li`) and display name, empty for
  /// none.
  final ({String address, String name}) author;

  final List<ListedRelease> releases;

  Map<String, Object?> toJson() => {
    'format': releaseFormat,
    'address': '$address',
    if (within case final within?)
      'within': '$within'
    else ...{
      'author': {'address': author.address, 'name': author.name},
      'releases': [for (final release in releases) release.toJson()],
    },
  };
}

/// A release as a [ReleaseListing] names it.
final class ListedRelease {
  const ListedRelease({
    required this.version,
    required this.releasedAt,
    required this.license,
    required this.counts,
    this.notes = '',
    this.tags = const [],
  });

  factory ListedRelease._(Object? json) => switch (json) {
    {
      'version': final int version,
      'releasedAt': final String releasedAt,
      'license': final String license,
      'notes': final String notes,
      'tags': final List<Object?> tags,
      'counts': final Object counts,
    }
        when version > 0 =>
      ListedRelease(
        version: version,
        releasedAt: DateTime.parse(releasedAt).toUtc(),
        license: license,
        notes: notes,
        tags: [
          for (final tag in tags)
            if (tag case final String name) name,
        ],
        counts: _counts(counts),
      ),
    _ => throw const FormatException('No release'),
  };

  final int version;
  final DateTime releasedAt;
  final String license;
  final String notes;
  final List<String> tags;
  final ReleaseCounts counts;

  Map<String, Object?> toJson() => {
    'version': version,
    'releasedAt': releasedAt.toUtc().toIso8601String(),
    'license': license,
    'notes': notes,
    'tags': tags,
    'counts': _countsToJson(counts),
  };
}

/// What a release says of itself, never changed: it is a file of the
/// release as any other ([aboutPath]), so its hash holds for it too, and for
/// whose release it is and which.
final class ReleaseAbout {
  const ReleaseAbout({
    required this.address,
    required this.version,
    required this.releasedAt,
    required this.notes,
    required this.title,
    required this.license,
    required this.counts,
    this.secondaryTitle,
    this.description,
    this.frontLanguage,
    this.backLanguage,
    this.licenseHolder,
    this.licenseYear,
    this.basedOn,
    this.colorName,
  });

  /// Reads [text]; throws a [FormatException] for anything else.
  factory ReleaseAbout.read(String text) {
    final json = _object(text);
    String? maybe(String name) => switch (json[name]) {
      null => null,
      final String value => value,
      _ => throw FormatException('$name is no text'),
    };
    return switch (json) {
      {
        'version': final int version,
        'releasedAt': final String releasedAt,
        'notes': final String notes,
        'title': final String title,
        'license': final String license,
        'counts': final Object counts,
      }
          when version > 0 =>
        ReleaseAbout(
          address: _address(json['address']),
          version: version,
          releasedAt: DateTime.parse(releasedAt).toUtc(),
          notes: notes,
          title: title,
          license: license,
          counts: _counts(counts),
          secondaryTitle: maybe('secondaryTitle'),
          description: maybe('description'),
          frontLanguage: maybe('frontLanguage'),
          backLanguage: maybe('backLanguage'),
          licenseHolder: maybe('licenseHolder'),
          licenseYear: switch (json['licenseYear']) {
            final int year => year,
            _ => null,
          },
          basedOn: maybe('basedOn'),
          colorName: maybe('colorName'),
        ),
      _ => throw const FormatException('Not what a release says of itself'),
    };
  }

  final StudysetAddress address;
  final int version;
  final DateTime releasedAt;

  /// What changed; empty for nothing said.
  final String notes;

  final String title;
  final String? secondaryTitle;

  /// Rich text, as its JSON.
  final String? description;
  final String? frontLanguage;
  final String? backLanguage;
  final String license;
  final String? licenseHolder;
  final int? licenseYear;

  /// Where the studyset it is a copy of is.
  final String? basedOn;
  final String? colorName;
  final ReleaseCounts counts;

  /// Its JSON, as the release holds it.
  String get text =>
      '${const JsonEncoder.withIndent('  ').convert({
        'address': '$address',
        'backLanguage': ?backLanguage,
        'basedOn': ?basedOn,
        'colorName': ?colorName,
        'counts': _countsToJson(counts),
        'description': ?description,
        'format': releaseFormat,
        'frontLanguage': ?frontLanguage,
        'license': license,
        'licenseHolder': ?licenseHolder,
        'licenseYear': ?licenseYear,
        'notes': notes,
        'releasedAt': releasedAt.toUtc().toIso8601String(),
        'secondaryTitle': ?secondaryTitle,
        'title': title,
        'version': version,
      })}\n';
}

/// A file of a release: where in it, how large, and its SHA-256.
typedef ReleasedFile = ({String path, int size, String sha256});

/// Everything a release holds, by hash, and the [hash] of it all: what a
/// version is pinned by (ADR 0065, D9).
final class ReleaseDocument {
  ReleaseDocument._(this.aboutText, this.about, this.files);

  /// The document of the release saying [about] of itself and holding
  /// [files].
  factory ReleaseDocument.of(ReleaseAbout about, List<ReleasedFile> files) {
    final text = about.text;
    final bytes = utf8.encode(text);
    return ReleaseDocument._(
      text,
      about,
      [
        ...files,
        (
          path: aboutPath,
          size: bytes.length,
          sha256: '${sha256.convert(bytes)}',
        ),
      ]..sort((a, b) => a.path.compareTo(b.path)),
    );
  }

  /// Reads [text]; throws a [FormatException] for anything else, and where
  /// what it says doesn't fit together: its hash and its files, or what the
  /// release says of itself and that file's hash.
  factory ReleaseDocument.read(String text) {
    final json = _object(text);
    if (json case {
      'hash': final String hash,
      'about': final String about,
      'files': final List<Object?> listed,
    }) {
      final files = [for (final file in listed) _file(file)];
      for (var i = 1; i < files.length; i++) {
        // So each path comes once, and the hash has one way to be made.
        if (files[i - 1].path.compareTo(files[i].path) >= 0) {
          throw const FormatException('Files out of order');
        }
      }
      final document = ReleaseDocument._(
        about,
        ReleaseAbout.read(about),
        files,
      );
      final bytes = utf8.encode(about);
      if (document.hash != hash ||
          !document.holds(aboutPath, bytes) ||
          document.fileAt('studyset.json') == null) {
        throw const FormatException('A release that contradicts itself');
      }
      return document;
    }
    throw const FormatException('Not what a release holds');
  }

  /// What the release says of itself, as it holds it, and read.
  final String aboutText;
  final ReleaseAbout about;

  /// Its files, in the order of their paths.
  final List<ReleasedFile> files;

  late final _byPath = {for (final file in files) file.path: file};

  /// The SHA-256 of a line for each file, in the order of their paths: its
  /// hash, two spaces, its path (as `sha256sum` writes them).
  late final String hash =
      'sha256:${sha256.convert(utf8.encode([for (final file in files) '${file.sha256}  ${file.path}\n'].join()))}';

  /// The JSON files the bundles hold, in their order: every one but
  /// [aboutPath].
  late final List<ReleasedFile> content = [
    for (final file in files)
      if (file.path != aboutPath && !file.path.startsWith(filesFolder)) file,
  ];

  /// The files the content names.
  late final List<ReleasedFile> media = [
    for (final file in files)
      if (file.path.startsWith(filesFolder)) file,
  ];

  /// Bundle [number]'s files; none past the last.
  List<ReleasedFile> bundle(int number) =>
      content.skip(number * bundleSize).take(bundleSize).toList();

  /// The file at [path]; null for none.
  ReleasedFile? fileAt(String path) => _byPath[path];

  /// Whether [bytes] are the file at [path].
  bool holds(String path, List<int> bytes) {
    final file = fileAt(path);
    return file != null &&
        file.size == bytes.length &&
        file.sha256 == '${sha256.convert(bytes)}';
  }

  Map<String, Object?> toJson() => {
    'format': releaseFormat,
    'hash': hash,
    'about': aboutText,
    'files': [
      for (final file in files)
        {'path': file.path, 'size': file.size, 'sha256': file.sha256},
    ],
  };

  static ReleasedFile _file(Object? json) {
    if (json
        case {
          'path': final String path,
          'size': final int size,
          'sha256': final String sha256,
        }
        when size >= 0 && isSha256(sha256) && _isPath(path)) {
      // Such a file is named by its hash, which is so checked with it.
      if (path.startsWith(filesFolder) && path != '$filesFolder$sha256') {
        throw FormatException('$path is not named by its hash');
      }
      return (path: path, size: size, sha256: sha256);
    }
    throw const FormatException('Not a file of a release');
  }

  static final _segment = RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]*$');

  static bool _isPath(String path) =>
      path.length <= 1000 && path.split('/').every(_segment.hasMatch);
}

/// A bundle's files, by path, as [text] holds them; throws a
/// [FormatException] for anything else.
Map<String, String> readBundle(String text) => switch (_object(text)['files']) {
  final Map<String, Object?> files => {
    for (final MapEntry(:key, :value) in files.entries)
      if (value case final String json) key: json,
  },
  _ => throw const FormatException('Not a bundle'),
};

/// The bundle of [files], by path, as its JSON.
String bundleOf(Map<String, String> files) =>
    jsonEncode({'format': releaseFormat, 'files': files});

Map<String, Object?> _object(String text) => switch (jsonDecode(text)) {
  // What says of itself which format it has, and no other than this one.
  final Map<String, Object?> json when json['format'] == releaseFormat => json,
  _ => throw const FormatException('Of another format'),
};

StudysetAddress _address(Object? json) => switch (json) {
  final String text when StudysetAddress.tryParse(text) != null =>
    StudysetAddress.tryParse(text)!,
  _ => throw const FormatException('No address of a studyset'),
};
