import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_halkyon_server/src/distribution/release_document.dart';
import 'package:halkyone_halkyon_server/src/distribution/studyset_sources.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:halkyone_halkyon_server/src/publish/release_license.dart';
import 'package:halkyone_halkyon_server/src/publish/release_repository.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

// Studysets published on other instances, for people here to learn from (ADR
// 0005, stage 5; ADR 0065, D7 to D10): fetched by this instance as somebody
// asks for one by its address, checked, and kept for a while. Their instance
// learns that this one asked, never who.

/// How long a studyset's releases are taken as they were last read.
const listingLifetime = Duration(hours: 6);

/// The same for who asks for it by its address, wanting the latest.
const freshLifetime = Duration(minutes: 1);

/// How long a release's files are kept after somebody last needed them.
const keptFor = Duration(days: 90);

/// The longest a listing is, and what a release says of itself, in
/// characters.
const maxListingLength = 2 * 1024 * 1024;
const maxAboutLength = 512 * 1024;

/// The most files a release from elsewhere holds, and bytes in all.
const maxReleaseFiles = 200000;
const maxReleaseBytes = 4 * 1024 * 1024 * 1024;

/// How often somebody has the instance ask others for a studyset in an hour.
final _searchesPerPerson = DatabaseRateLimiter(
  RateLimiterConfig(
    domain: 'elsewhere_find',
    source: 'per_person',
    maxAttempts: 120,
    timeframe: const Duration(hours: 1),
  ),
);

Never _refused(ElsewhereRefusal reason) =>
    throw ElsewhereRefusedException(reason: reason);

/// The studyset at [address] on another instance, as [person] asks for it:
/// as last read where that isn't long ago, which it is sooner when they want
/// it [fresh]. Its latest release is known then ([aboutOf]). Throws an
/// [ElsewhereRefusedException].
Future<ElsewhereStudyset> findElsewhere(
  Session session,
  UuidValue person,
  StudysetAddress address, {
  required bool fresh,
}) async {
  if (StudysetSources.of(session.serverpod).hosts.isEmpty) {
    _refused(ElsewhereRefusal.notOffered);
  }
  final now = clock.now().toUtc();
  final known = await _at(session, address);
  if (known != null &&
      now.difference(known.checkedAt) <
          (fresh ? freshLifetime : listingLifetime)) {
    return known.goneAt == null ? known : _refused(ElsewhereRefusal.notFound);
  }
  if (!await _searchesPerPerson.tryRecordAttempt(session, key: person.uuid)) {
    _refused(ElsewhereRefusal.tooOften);
  }
  final ReleaseListing listing;
  try {
    listing = await _listingAt(session, address);
  } on SourceException catch (error) {
    session.log('Not found elsewhere: $error', level: LogLevel.debug);
    switch (error.failure) {
      case SourceFailure.unavailable when known != null && known.goneAt == null:
        // What was read before still stands.
        return known;
      case SourceFailure.unavailable:
        _refused(ElsewhereRefusal.notReached);
      case SourceFailure.unreadable:
        _refused(ElsewhereRefusal.notTaken);
      case SourceFailure.notFound:
        if (known != null) {
          await _forget(session, known, now);
        }
        _refused(ElsewhereRefusal.notFound);
    }
  }
  // A studyset inside a published one leads to that one.
  final studyset = await _keep(session, listing, now);
  await releaseElsewhere(session, studyset, listing.releases.first.version);
  return studyset;
}

/// What the sources say of [address], or, for a studyset inside a published
/// one, of that one.
Future<ReleaseListing> _listingAt(
  Session session,
  StudysetAddress address,
) async {
  var at = address;
  for (var i = 0; i < 2; i++) {
    final ReleaseListing listing;
    final text = await SourceClient.of(session.serverpod).text(session, at);
    if (text.length > maxListingLength) {
      throw SourceException(SourceFailure.unreadable, '$at: too long');
    }
    try {
      listing = ReleaseListing.read(text);
    } on FormatException catch (error) {
      throw SourceException(SourceFailure.unreadable, '$at: ${error.message}');
    }
    if (listing.address != at) {
      throw SourceException(SourceFailure.unreadable, '$at: is another');
    }
    final within = listing.within;
    if (within == null) {
      // An instance speaks for its own people alone, and by names that can't
      // pass for something else.
      final (address: author, :name) = listing.author;
      if (!RegExp(
            '^[A-Za-z0-9_.-]{1,100}@${RegExp.escape(at.host)}\$',
          ).hasMatch(author) ||
          name.length > 200 ||
          name.contains(RegExp(r'[\p{C}\n]', unicode: true))) {
        throw SourceException(SourceFailure.unreadable, '$at: its author');
      }
      if (listing.releases.isEmpty) {
        throw SourceException(SourceFailure.notFound, '$at: no releases');
      }
      return listing;
    }
    // An instance speaks for its own studysets alone.
    if (within.host != at.host) {
      break;
    }
    at = within;
  }
  throw SourceException(SourceFailure.unreadable, '$address: leads nowhere');
}

Future<ElsewhereStudyset?> _at(Session session, StudysetAddress address) =>
    // SELECT … FROM "elsewhere_studyset" WHERE "address" = $1
    ElsewhereStudyset.db.findFirstRow(
      session,
      where: (t) => t.address.equals('$address'),
    );

Future<ElsewhereStudyset> _keep(
  Session session,
  ReleaseListing listing,
  DateTime now,
) async => (await ElsewhereStudyset.db.upsertRow(
  // INSERT INTO "elsewhere_studyset" (…) VALUES (…)
  //   ON CONFLICT ("address") DO UPDATE SET …
  session,
  ElsewhereStudyset(
    publicId: UuidValue.fromString(listing.address.id),
    address: '${listing.address}',
    listing: jsonEncode(listing.toJson()),
    checkedAt: now,
  ),
  conflictColumns: (t) => [t.address],
))!;

/// Takes note that [studyset] is given out no longer: what was kept of it
/// goes, but for the hashes, which hold should it come back.
Future<void> _forget(
  Session session,
  ElsewhereStudyset studyset,
  DateTime now,
) async {
  // UPDATE "elsewhere_studyset" SET … WHERE "id" = $1
  await ElsewhereStudyset.db.updateRow(
    session,
    studyset.copyWith(checkedAt: now, goneAt: studyset.goneAt ?? now),
  );
  final folder = Directory('${_folder.path}/${studyset.publicId.uuid}');
  if (folder.existsSync()) {
    await folder.delete(recursive: true);
  }
}

/// The studyset of another instance known here as [publicId]; null for none,
/// and for one no longer given out.
Future<ElsewhereStudyset?> elsewhereStudyset(
  Session session,
  UuidValue publicId,
) =>
    // SELECT … FROM "elsewhere_studyset"
    //   WHERE "publicId" = $1 AND "goneAt" IS NULL
    ElsewhereStudyset.db.findFirstRow(
      session,
      where: (t) => t.publicId.equals(publicId) & t.goneAt.equals(null),
    );

/// The licence of the latest release known here of the studyset of another
/// instance [publicId]; null for one nobody here asked for.
Future<String?> licenseElsewhere(Session session, UuidValue publicId) async {
  // SELECT … FROM "elsewhere_release" r JOIN "elsewhere_studyset" s …
  //   WHERE s."publicId" = $1 ORDER BY r."version" DESC LIMIT 1
  final studyset = await ElsewhereStudyset.db.findFirstRow(
    session,
    where: (t) => t.publicId.equals(publicId),
  );
  final release = studyset == null
      ? null
      : await ElsewhereRelease.db.findFirstRow(
          session,
          where: (t) => t.elsewhereStudysetId.equals(studyset.id),
          orderBy: (t) => t.version.desc(),
        );
  return release == null ? null : ReleaseAbout.read(release.about).license;
}

/// What the latest release of [studyset] says of itself.
Future<ReleaseAbout> aboutOf(
  Session session,
  ElsewhereStudyset studyset,
) async {
  final latest = ReleaseListing.read(studyset.listing).releases.first.version;
  return (await releaseElsewhere(session, studyset, latest)).about;
}

/// What release [version] of [studyset] holds: as kept, or fetched now and
/// checked. A version is pinned by its hash as it is first fetched, and
/// refused for good where it later holds something else (ADR 0065, D9).
/// Throws an [ElsewhereRefusedException].
Future<ReleaseDocument> releaseElsewhere(
  Session session,
  ElsewhereStudyset studyset,
  int version,
) async {
  final now = clock.now().toUtc();
  final address = StudysetAddress.tryParse(studyset.address)!;
  // SELECT … FROM "elsewhere_release"
  //   WHERE "elsewhereStudysetId" = $1 AND "version" = $2
  Future<ElsewhereRelease?> pinned() => ElsewhereRelease.db.findFirstRow(
    session,
    where: (t) =>
        t.elsewhereStudysetId.equals(studyset.id) & t.version.equals(version),
  );
  final pin = await pinned();
  final file = _contentsFile(studyset, version);
  if (pin != null) {
    if (now.difference(pin.usedAt) > const Duration(days: 1)) {
      // UPDATE "elsewhere_release" SET "usedAt" = $1 WHERE "id" = $2
      await ElsewhereRelease.db.updateRow(session, pin.copyWith(usedAt: now));
    }
    if (await _keptDocument(file, pin.hash) case final document?) {
      return document;
    }
  }
  final text = await _fetched(
    () =>
        SourceClient.of(session.serverpod).text(session, address, '/$version'),
  );
  final ReleaseDocument document;
  try {
    document = ReleaseDocument.read(text);
  } on FormatException catch (error) {
    session.log('$address v$version: ${error.message}');
    _refused(ElsewhereRefusal.notTaken);
  }
  final about = document.about;
  if (about.address != address || about.version != version) {
    // Another release, whoever gave it.
    _refused(ElsewhereRefusal.notTaken);
  }
  if (pin != null && pin.hash != document.hash) {
    session.log(
      '$address v$version was ${pin.hash} and is ${document.hash} now.',
      level: LogLevel.warning,
    );
    _refused(ElsewhereRefusal.changed);
  }
  final largest = HalkyonBase.of(session.serverpod).files?.maxBytes ?? 0;
  if (!allowsPublishing(about.license) ||
      document.aboutText.length > maxAboutLength ||
      document.files.length > maxReleaseFiles ||
      document.files.fold(0, (sum, file) => sum + file.size) >
          maxReleaseBytes ||
      document.media.any((file) => file.size > largest)) {
    _refused(ElsewhereRefusal.notTaken);
  }
  if (pin == null) {
    // INSERT INTO "elsewhere_release" (…) VALUES (…) ON CONFLICT DO NOTHING
    await ElsewhereRelease.db.insert(session, [
      ElsewhereRelease(
        elsewhereStudysetId: studyset.id!,
        version: version,
        hash: document.hash,
        about: document.aboutText,
        usedAt: now,
      ),
    ], ignoreConflicts: true);
    // Another asking at the same time may have been first.
    if ((await pinned())?.hash != document.hash) {
      _refused(ElsewhereRefusal.changed);
    }
  }
  await _write(file, utf8.encode(text));
  return document;
}

/// Files [start] to [start] + [count] of the JSON files of release
/// [version] of [studyset], in the order of their paths, how many there are
/// in all, and the files its content names. Throws an
/// [ElsewhereRefusedException].
Future<({Map<String, String> items, int total, List<String> files})>
partElsewhere(
  Session session,
  ElsewhereStudyset studyset,
  int version, {
  required int start,
  required int count,
}) async {
  final document = await releaseElsewhere(session, studyset, version);
  final total = document.content.length;
  final end = min(start + count, total);
  final items = <String, String>{};
  for (var number = start ~/ bundleSize; number * bundleSize < end; number++) {
    final bundle = await _bundle(session, studyset, document, number);
    final first = number * bundleSize;
    for (final (i, file) in document.bundle(number).indexed) {
      if (first + i >= start && first + i < end) {
        items[file.path] = bundle[file.path]!;
      }
    }
  }
  return (
    items: items,
    total: total,
    files: [for (final file in document.media) file.sha256],
  );
}

/// Bundle [number] of [document], each file checked against its hash.
Future<Map<String, String>> _bundle(
  Session session,
  ElsewhereStudyset studyset,
  ReleaseDocument document,
  int number,
) async {
  final version = document.about.version;
  final file = File(
    '${_contentsFile(studyset, version).parent.path}/bundles/$number.json',
  );
  if (file.existsSync()) {
    return readBundle(await file.readAsString());
  }
  return await _once(file, () async {
    final text = await _fetched(
      () => SourceClient.of(session.serverpod).text(
        session,
        document.about.address,
        '/$version/bundles/$number',
      ),
    );
    final Map<String, String> given;
    try {
      given = readBundle(text);
    } on FormatException {
      _refused(ElsewhereRefusal.notTaken);
    }
    final bundle = <String, String>{};
    for (final (:path, size: _, sha256: _) in document.bundle(number)) {
      final json = given[path];
      if (json == null || !document.holds(path, utf8.encode(json))) {
        _refused(ElsewhereRefusal.changed);
      }
      if (!_mayBePassedOn(path, json, document.about.license)) {
        _refused(ElsewhereRefusal.notTaken);
      }
      bundle[path] = json;
    }
    await _write(file, utf8.encode(bundleOf(bundle)));
    return bundle;
  });
}

/// Whether a release under [license] may hold [json] at [path]: a studyset
/// in it with a licence of its own has one that allows passing it on, and
/// the published one's is the release's, as each instance has it before a
/// studyset is published.
bool _mayBePassedOn(String path, String json, String license) {
  if (path != 'studyset.json' && !path.endsWith('/studyset.json')) {
    return true;
  }
  try {
    final own = switch (jsonDecode(json)) {
      {'payload': {'license': final String own}} => own.trim(),
      _ => '',
    };
    return path == 'studyset.json'
        ? own.toUpperCase() == license.trim().toUpperCase()
        : own.isEmpty || allowsPublishing(own);
  } on FormatException {
    return false;
  }
}

/// The file [sha256] of release [version] of [studyset]; null where the
/// release has none. Throws an [ElsewhereRefusedException].
Future<Uint8List?> fileElsewhere(
  Session session,
  ElsewhereStudyset studyset,
  int version,
  String sha256,
) async {
  final document = await releaseElsewhere(session, studyset, version);
  final path = '$filesFolder$sha256';
  if (document.fileAt(path) == null) {
    return null;
  }
  final release = _contentsFile(studyset, version).parent;
  final file = File('${release.path}/$path');
  if (file.existsSync()) {
    return await file.readAsBytes();
  }
  return await _once(file, () async {
    // An earlier release may have brought it.
    await for (final other in release.parent.list()) {
      final same = File('${other.path}/$path');
      if (same.existsSync()) {
        final bytes = await same.readAsBytes();
        await _write(file, bytes);
        return bytes;
      }
    }
    final bytes = await _fetched(
      () => SourceClient.of(session.serverpod).get(
        session,
        document.about.address,
        '/$version/$path',
      ),
    );
    if (!document.holds(path, bytes)) {
      _refused(ElsewhereRefusal.changed);
    }
    await _write(file, bytes);
    return bytes;
  });
}

/// Deletes the files of the releases nobody here needed for [keptFor], and
/// those of none known; returns how many releases went. Their hashes stay.
Future<int> pruneElsewhere(Session session, {required DateTime now}) async {
  if (!_folder.existsSync()) {
    return 0;
  }
  // SELECT s."publicId", r."version" FROM "elsewhere_release" r
  //   JOIN "elsewhere_studyset" s ON … WHERE r."usedAt" > $1
  final wanted = {
    for (final row in await session.db.unsafeQuery(
      'SELECT s."publicId"::text, r."version" FROM "elsewhere_release" r '
      'JOIN "elsewhere_studyset" s ON s."id" = r."elsewhereStudysetId" '
      'WHERE r."usedAt" > @since',
      parameters: QueryParameters.named({
        'since': now.toUtc().subtract(keptFor),
      }),
    ))
      '${row[0]}/${row[1]}',
  };
  var pruned = 0;
  for (final studyset in _folder.listSync().whereType<Directory>()) {
    final id = _nameOf(studyset);
    for (final release in studyset.listSync().whereType<Directory>()) {
      if (!wanted.contains('$id/${_nameOf(release)}')) {
        await release.delete(recursive: true);
        pruned++;
      }
    }
    if (studyset.listSync().isEmpty) {
      await studyset.delete();
    }
  }
  return pruned;
}

String _nameOf(Directory folder) =>
    folder.uri.pathSegments.lastWhere((segment) => segment.isNotEmpty);

/// Where releases of other instances are kept: beside the repositories of
/// those published here, whose names end in `.git`, which alone are backed
/// up.
Directory get _folder => Directory('${repositoriesFolder.path}/elsewhere');

File _contentsFile(ElsewhereStudyset studyset, int version) => File(
  '${_folder.path}/${studyset.publicId.uuid}/$version/contents.json',
);

/// The documents read last, by hash: an app adding a studyset asks for each of
/// its files, thousands maybe, and every time what the release holds.
final _lastRead = <String, ReleaseDocument>{};

/// The document kept in [file], if it is the one of [hash]; null for none.
Future<ReleaseDocument?> _keptDocument(File file, String hash) async {
  if (!file.existsSync()) {
    return null;
  }
  if (_lastRead.remove(hash) case final document?) {
    return _lastRead[hash] = document;
  }
  try {
    final document = ReleaseDocument.read(await file.readAsString());
    if (document.hash != hash) {
      return null;
    }
    if (_lastRead.length >= 4) {
      _lastRead.remove(_lastRead.keys.first);
    }
    return _lastRead[hash] = document;
  } on FormatException {
    return null;
  }
}

var _writes = 0;

/// Writes [bytes] to [file] whole or not at all.
Future<void> _write(File file, List<int> bytes) async {
  await file.parent.create(recursive: true);
  final written = File('${file.path}.${pid}_${_writes++}');
  await written.writeAsBytes(bytes, flush: true);
  await written.rename(file.path);
}

final _fetching = <String, Future<Object>>{};

/// What [fetch] gives, for everyone asking for [file] meanwhile: an app whose
/// connection timed out asks again.
Future<T> _once<T extends Object>(File file, Future<T> Function() fetch) async {
  if (_fetching[file.path] case final running?) {
    return await running as T;
  }
  final running = fetch();
  _fetching[file.path] = running;
  try {
    return await running;
  } finally {
    final _ = _fetching.remove(file.path);
  }
}

/// What [fetch] gives; a [SourceException] as the caller is told it.
Future<T> _fetched<T>(Future<T> Function() fetch) async {
  try {
    return await fetch();
  } on SourceException catch (error) {
    _refused(
      switch (error.failure) {
        SourceFailure.notFound => ElsewhereRefusal.notFound,
        SourceFailure.unavailable => ElsewhereRefusal.notReached,
        SourceFailure.unreadable => ElsewhereRefusal.notTaken,
      },
    );
  }
}
