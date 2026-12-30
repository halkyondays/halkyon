import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_halkyon_distribution/halkyone_halkyon_distribution.dart';
import 'package:halkyone_halkyon_server/src/distribution/studyset_sources.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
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
    listing = await wholeListingFrom(
      SourceClient.of(session.serverpod).on(session),
      address,
    );
  } on SourceException catch (error) {
    session.log('Not found elsewhere: $error', level: LogLevel.debug);
    switch (error.failure) {
      case SourceFailure.unavailable when known != null && known.goneAt == null:
        // What was read before still stands.
        return known;
      case SourceFailure.unavailable:
        _refused(ElsewhereRefusal.notReached);
      case SourceFailure.unreadable || SourceFailure.changed:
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

/// Has the studyset that [link] leads to, where somebody here has it, asked
/// for anew by the next who needs its latest release, as a post on its own
/// instance, [host], names it: it may be of a new one. In a minute, by when an
/// index has it too.
Future<void> expectRelease(
  Session session,
  String? link, {
  required String? host,
  required Transaction transaction,
}) async {
  final address = StudysetAddress.linked(link);
  if (address == null || address.host != host) {
    return;
  }
  final then = clock.now().toUtc().subtract(listingLifetime - freshLifetime);
  // UPDATE "elsewhere_studyset" SET "checkedAt" = $1
  //   WHERE "address" = $2 AND "checkedAt" > $1
  await ElsewhereStudyset.db.updateWhere(
    session,
    columnValues: (t) => [t.checkedAt(then)],
    where: (t) => t.address.equals('$address') & (t.checkedAt > then),
    transaction: transaction,
  );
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
  await _keptOf(studyset).delete();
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
  final kept = _keptOf(studyset);
  if (pin != null) {
    if (pin.contradictedAt != null &&
        StudysetSources.of(session.serverpod).sums != null) {
      _refused(ElsewhereRefusal.changed);
    }
    if (now.difference(pin.usedAt) > const Duration(days: 1)) {
      // UPDATE "elsewhere_release" SET "usedAt" = $1 WHERE "id" = $2
      await ElsewhereRelease.db.updateRow(
        session,
        pin.copyWith(usedAt: now),
        columns: (t) => [t.usedAt],
      );
    }
    if (await kept.document(version, pin.hash) case final document?) {
      return document;
    }
  }
  final client = SourceClient.of(session.serverpod);
  final (:document, :text) = await _fetched(
    session,
    () => documentFrom(
      client.on(session),
      address,
      version,
      maxFileBytes: HalkyonBase.of(session.serverpod).files?.maxBytes ?? 0,
      hash: pin?.hash,
    ),
  );
  if (pin == null) {
    // The index's word, where the operator takes one's: another hash is
    // refused, and one it can't say now is asked for later ([checkSums]).
    final sum = await client.sum(session, address, version);
    if (sum != null && sum != document.hash) {
      session.log(
        '$address v$version is ${document.hash}, and $sum to the index.',
        level: LogLevel.warning,
      );
      _refused(ElsewhereRefusal.changed);
    }
    // INSERT INTO "elsewhere_release" (…) VALUES (…) ON CONFLICT DO NOTHING
    await ElsewhereRelease.db.insert(session, [
      ElsewhereRelease(
        elsewhereStudysetId: studyset.id!,
        version: version,
        hash: document.hash,
        about: document.aboutText,
        usedAt: now,
        vouchedAt: sum == null ? null : now,
      ),
    ], ignoreConflicts: true);
    // Another asking at the same time may have been first.
    if ((await pinned())?.hash != document.hash) {
      _refused(ElsewhereRefusal.changed);
    }
  }
  await kept.keep(version, text);
  return document;
}

/// The most hashes [checkSums] asks the index for at once.
const maxSumsAsked = 1000;

/// Asks the index the operator named for the hashes it hasn't vouched for
/// yet, of releases somebody needed lately; one it contradicts is had no
/// longer. Returns how many it does.
Future<int> checkSums(Session session, {required DateTime now}) async {
  if (StudysetSources.of(session.serverpod).sums == null) {
    return 0;
  }
  // SELECT … FROM "elsewhere_release"
  //   WHERE "vouchedAt" IS NULL AND "usedAt" > $1
  //   ORDER BY "usedAt" DESC LIMIT 1000
  final releases = await ElsewhereRelease.db.find(
    session,
    where: (t) =>
        t.vouchedAt.equals(null) & (t.usedAt > now.toUtc().subtract(keptFor)),
    orderBy: (t) => t.usedAt.desc(),
    limit: maxSumsAsked,
  );
  // SELECT … FROM "elsewhere_studyset" WHERE "id" IN (…)
  final studysets = {
    for (final studyset in await ElsewhereStudyset.db.find(
      session,
      where: (t) => t.id.inSet({
        for (final release in releases) release.elsewhereStudysetId,
      }),
    ))
      studyset.id: studyset,
  };
  var contradicted = 0;
  for (final release in releases) {
    final studyset = studysets[release.elsewhereStudysetId];
    if (studyset == null) {
      continue;
    }
    final sum = await SourceClient.of(session.serverpod).sum(
      session,
      StudysetAddress.tryParse(studyset.address)!,
      release.version,
    );
    if (sum == null) {
      continue;
    }
    final holds = sum == release.hash;
    if (!holds) {
      contradicted++;
      session.log(
        '${studyset.address} v${release.version} is ${release.hash} here, '
        'and $sum to the index.',
        level: LogLevel.warning,
      );
    }
    // UPDATE "elsewhere_release" SET "vouchedAt" = …, "contradictedAt" = …
    //   WHERE "id" = $1
    await ElsewhereRelease.db.updateRow(
      session,
      release.copyWith(
        vouchedAt: holds ? now.toUtc() : null,
        contradictedAt: holds ? null : release.contradictedAt ?? now.toUtc(),
      ),
      columns: (t) => [t.vouchedAt, t.contradictedAt],
    );
  }
  return contradicted;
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
    final bundle = await _fetched(
      session,
      () => _keptOf(studyset).bundle(
        document,
        number,
        SourceClient.of(session.serverpod).on(session),
      ),
    );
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

/// The file [sha256] of release [version] of [studyset]; null where the
/// release has none. Throws an [ElsewhereRefusedException].
Future<Uint8List?> fileElsewhere(
  Session session,
  ElsewhereStudyset studyset,
  int version,
  String sha256,
) async {
  final document = await releaseElsewhere(session, studyset, version);
  if (document.fileAt('$filesFolder$sha256') == null) {
    return null;
  }
  return await _fetched(
    session,
    () => _keptOf(studyset).file(
      document,
      sha256,
      SourceClient.of(session.serverpod).on(session),
    ),
  );
}

/// Deletes the files of the releases nobody here needed for [keptFor], and
/// those of none known; returns how many releases went. Their hashes stay.
Future<int> pruneElsewhere(Session session, {required DateTime now}) async {
  if (!_folder.existsSync()) {
    return 0;
  }
  // SELECT s."publicId", r."version" FROM "elsewhere_release" r
  //   JOIN "elsewhere_studyset" s ON … WHERE r."usedAt" > $1
  final wanted = <String, Set<int>>{};
  for (final row in await session.db.unsafeQuery(
    'SELECT s."publicId"::text, r."version" FROM "elsewhere_release" r '
    'JOIN "elsewhere_studyset" s ON s."id" = r."elsewhereStudysetId" '
    'WHERE r."usedAt" > @since',
    parameters: QueryParameters.named({
      'since': now.toUtc().subtract(keptFor),
    }),
  )) {
    wanted.putIfAbsent(row[0]! as String, () => {}).add(row[1]! as int);
  }
  var pruned = 0;
  for (final folder in _folder.listSync().whereType<Directory>()) {
    final id = folder.uri.pathSegments.lastWhere((each) => each.isNotEmpty);
    pruned += await KeptStudyset(folder).prune(wanted[id] ?? const {});
    if (folder.listSync().isEmpty) {
      await folder.delete();
    }
  }
  return pruned;
}

/// Where releases of other instances are kept: beside the repositories of
/// those published here, whose names end in `.git`, which alone are backed
/// up.
Directory get _folder => Directory('${repositoriesFolder.path}/elsewhere');

KeptStudyset _keptOf(ElsewhereStudyset studyset) =>
    KeptStudyset(Directory('${_folder.path}/${studyset.publicId.uuid}'));

/// What [fetch] gives; a [SourceException] as the caller is told it.
Future<T> _fetched<T>(Session session, Future<T> Function() fetch) async {
  try {
    return await fetch();
  } on SourceException catch (error) {
    session.log(
      'Not had from elsewhere: $error',
      level: error.failure == SourceFailure.changed
          ? LogLevel.warning
          : LogLevel.debug,
    );
    _refused(
      switch (error.failure) {
        SourceFailure.notFound => ElsewhereRefusal.notFound,
        SourceFailure.unavailable => ElsewhereRefusal.notReached,
        SourceFailure.unreadable => ElsewhereRefusal.notTaken,
        SourceFailure.changed => ElsewhereRefusal.changed,
      },
    );
  }
}
