import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:halkyone_halkyon_server/src/publish/part_names.dart';
import 'package:halkyone_halkyon_server/src/publish/release_repository.dart';
import 'package:serverpod/serverpod.dart';

/// A studyset of a release, the published one or one inside it: what its
/// page shows, and by [digest] whether a later release changes it.
final class ReleasePart {
  ReleasePart({
    required this.studysetId,
    required this.parentId,
    required this.position,
    required this.payload,
    required this.license,
  });

  final UuidValue studysetId;

  /// The studyset it is inside of; null for the published one.
  final UuidValue? parentId;

  /// Its place among those beside it.
  final String position;

  final Map<String, Object?> payload;

  /// Its licence, its own or the nearest above; null for none.
  final String? license;

  int studysets = 0;
  int cards = 0;
  int notes = 0;
  int paths = 0;
  int pdfs = 0;

  /// The SHA-256 of what it holds, with everything inside it. Where it is
  /// among others isn't part of it.
  late final String digest;

  /// The text the payload has under [key]; null for none.
  String? text(String key) => switch (payload[key]) {
    final String value when value.trim().isNotEmpty => value.trim(),
    _ => null,
  };
}

/// The studysets of a release with the JSON files [json], by path, the
/// published one first and each after the one it is inside of.
List<ReleasePart> partsOf(Map<String, String> json) {
  final directories = [
    for (final path in json.keys)
      if (path == _studyset || path.endsWith('/$_studyset'))
        path.substring(0, path.length - _studyset.length),
  ]..sort((a, b) => a.length.compareTo(b.length));
  final parts = <String, ReleasePart>{};
  final contents = <String, List<String>>{};
  for (final directory in directories) {
    final file =
        jsonDecode(json['$directory$_studyset']!) as Map<String, Object?>;
    final above = directory.isEmpty ? null : parts[_above(directory)];
    if (directory.isNotEmpty && above == null) {
      continue;
    }
    final payload = switch (file['payload']) {
      final Map<String, Object?> payload => payload,
      _ => const <String, Object?>{},
    };
    parts[directory] = ReleasePart(
      studysetId: UuidValue.withValidation(file['id']! as String),
      parentId: above?.studysetId,
      position: switch (file['position']) {
        final String position => position,
        _ => '',
      },
      payload: payload,
      license: switch (payload['license']) {
        final String own when own.trim().isNotEmpty => own.trim(),
        _ => above?.license,
      },
    );
    contents[directory] = [];
  }
  for (final path in json.keys.toList()..sort()) {
    final hash = '${sha256.convert(utf8.encode(json[path]!))}';
    final file = _item.firstMatch(path);
    for (
      String? directory = _directoryOf(path, parts);
      directory != null;
      directory = directory.isEmpty ? null : _above(directory)
    ) {
      final part = parts[directory]!;
      final inside = path.substring(directory.length);
      contents[directory]!.add(
        inside == _studyset
            ? '$inside ${sha256.convert(utf8.encode(jsonEncode(part.payload)))}'
            : '$inside $hash',
      );
      switch (file?[1]) {
        case 'cards':
          part.cards++;
        case 'notes':
          part.notes++;
        case 'pdfs':
          part.pdfs++;
        default:
          if (path.endsWith('/path.json')) {
            part.paths++;
          } else if (path == _studyset || path.endsWith('/$_studyset')) {
            part.studysets++;
          }
      }
    }
  }
  for (final MapEntry(key: directory, value: part) in parts.entries) {
    part.digest =
        '${sha256.convert(utf8.encode('${part.license}\n'
        '${contents[directory]!.join('\n')}'))}';
  }
  return [...parts.values];
}

const _studyset = 'studyset.json';

/// An item's file, its kind caught.
final _item = RegExp(r'(?:^|/)(cards|notes|pdfs)/[^/]+\.json$');

/// The directory [directory] (`<id>/<id>/`) is in.
String _above(String directory) => directory.substring(
  0,
  directory.lastIndexOf('/', directory.length - 2) + 1,
);

/// The directory of the studyset the file at [path] belongs to.
String? _directoryOf(String path, Map<String, ReleasePart> parts) {
  var directory = path.substring(0, path.lastIndexOf('/') + 1);
  while (!parts.containsKey(directory)) {
    if (directory.isEmpty) {
      return null;
    }
    directory = _above(directory);
  }
  return directory;
}

/// Records that release [version] of [published] holds [parts]: those new
/// here get their address, those there before keep theirs, also where they
/// come from another tree of the author's, and those no longer in it are
/// noted as gone. [description] is the published studyset's, as its release
/// has it.
///
/// Returns the parts the release brought or changed.
Future<List<PublishedPart>> recordParts(
  Session session, {
  required PublishedStudyset published,
  required int version,
  required List<ReleasePart> parts,
  required String? description,
  required Transaction transaction,
}) async {
  final ids = {for (final part in parts) part.studysetId};
  // SELECT … FROM "published_part" WHERE "publishedStudysetId" = $1
  //   OR ("authUserId" = $2 AND "studysetId" IN (…))
  final known = {
    for (final part in await PublishedPart.db.find(
      session,
      where: (t) =>
          t.publishedStudysetId.equals(published.id) |
          (t.authUserId.equals(published.authUserId) & t.studysetId.inSet(ids)),
      transaction: transaction,
    ))
      part.studysetId: part,
  };
  final fresh = [
    for (final part in parts)
      if (!known.containsKey(part.studysetId)) part,
  ];
  final names = await _newNames(session, [
    for (final part in fresh)
      if (part.parentId == null)
        published.slug
      else
        partSlugOf(part.text('title') ?? ''),
  ], transaction: transaction);
  PublishedPart rowOf(ReleasePart part, PublishedPart? before, String name) {
    final here = before?.publishedStudysetId == published.id;
    return PublishedPart(
      id: before?.id,
      publishedStudysetId: published.id!,
      authUserId: published.authUserId,
      studysetId: part.studysetId,
      actorId: before?.actorId ?? const Uuid().v4obj(),
      name: name,
      parentStudysetId: part.parentId,
      position: part.position,
      title: part.text('title') ?? '',
      secondaryTitle: part.text('secondaryTitle'),
      description: part.parentId == null
          ? description
          : switch (part.payload['description']) {
              final Map<String, Object?> description => jsonEncode(description),
              _ => null,
            },
      license: part.license,
      studysetCount: part.studysets,
      cardCount: part.cards,
      noteCount: part.notes,
      pathCount: part.paths,
      pdfCount: part.pdfs,
      digest: part.digest,
      firstVersion: here ? before!.firstVersion : version,
      // One that comes from another tree as it was is no news: its version
      // here is this one's all the same, as releases count per tree.
      changedVersion: here && before!.digest == part.digest
          ? before.changedVersion
          : version,
    );
  }

  // INSERT INTO "published_part" (…) VALUES (…), …
  final inserted = await PublishedPart.db.insert(session, [
    for (final (index, part) in fresh.indexed) rowOf(part, null, names[index]),
  ], transaction: transaction);
  final updates = [
    for (final part in parts)
      if (known[part.studysetId] case final before?)
        rowOf(part, before, before.name),
  ];
  // UPDATE "published_part" SET … WHERE "id" = …
  await PublishedPart.db.update(session, [
    ...updates,
    for (final part in known.values)
      if (!ids.contains(part.studysetId) && part.goneVersion == null)
        part.copyWith(goneVersion: version),
  ], transaction: transaction);
  return [
    ...inserted,
    for (final part in updates)
      if (known[part.studysetId]!.digest != part.digest) part,
  ];
}

/// A name for each of [slugs] that no studyset has yet.
Future<List<String>> _newNames(
  Session session,
  List<String> slugs, {
  required Transaction transaction,
}) async {
  final names = List<String?>.filled(slugs.length, null);
  while (names.contains(null)) {
    final given = names.nonNulls.toSet();
    for (final (index, slug) in slugs.indexed) {
      if (names[index] == null) {
        var name = newPartName(slug);
        while (!given.add(name)) {
          name = newPartName(slug);
        }
        names[index] = name;
      }
    }
    // SELECT … FROM "published_part" WHERE "name" IN (…)
    final taken = {
      for (final part in await PublishedPart.db.find(
        session,
        where: (t) => t.name.inSet(given),
        transaction: transaction,
      ))
        part.name,
    };
    for (final (index, name) in names.indexed) {
      if (taken.contains(name)) {
        names[index] = null;
      }
    }
  }
  return [...names.nonNulls];
}

/// Gives the studysets of every published one that has no parts yet their
/// addresses, from its latest release (those published before addresses
/// were; a migration's SQL can't read git). The newest release goes first
/// and keeps what it holds: a topic once published on its own as well is
/// its tree's.
Future<void> recordPartsOfEarlierReleases(Session session) async {
  // SELECT p."id" … ORDER BY the latest release, the newest first
  final missing = await session.db.unsafeQuery(
    'SELECT p."id", max(r."version") FROM "published_studyset" p '
    'JOIN "studyset_release" r ON r."publishedStudysetId" = p."id" '
    'WHERE NOT EXISTS (SELECT 1 FROM "published_part" t '
    'WHERE t."authUserId" = p."authUserId" '
    'AND t."studysetId" = p."studysetId") '
    'GROUP BY p."id" ORDER BY max(r."releasedAt") DESC',
  );
  for (final row in missing) {
    final version = row[1]! as int;
    // SELECT … FROM "published_studyset" WHERE "id" = $1
    final published = await PublishedStudyset.db.findById(
      session,
      row[0]! as int,
    );
    if (published == null) {
      continue;
    }
    final parts = partsOf(
      await repositoryOf(published.publicId).readJson(version),
    );
    await session.db.transaction((transaction) async {
      // SELECT "studysetId" FROM "published_part" WHERE "authUserId" = $1
      final taken = {
        for (final part in await PublishedPart.db.find(
          session,
          where: (t) => t.authUserId.equals(published.authUserId),
          transaction: transaction,
        ))
          part.studysetId,
      };
      if (taken.contains(published.studysetId)) {
        return;
      }
      // SELECT … FROM "studyset_release"
      //   WHERE "publishedStudysetId" = $1 AND "version" = $2
      final release = await StudysetRelease.db.findFirstRow(
        session,
        where: (t) =>
            t.publishedStudysetId.equals(published.id) &
            t.version.equals(version),
        transaction: transaction,
      );
      await recordParts(
        session,
        published: published,
        version: version,
        parts: [
          for (final part in parts)
            if (!taken.contains(part.studysetId)) part,
        ],
        description: release?.description,
        transaction: transaction,
      );
    });
  }
}
