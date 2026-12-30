import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_federation_server/federation.dart'
    show HalkyoneFederation, SenderLimit, VisitorLimit, authorityOf;
import 'package:halkyone_halkyon_distribution/halkyone_halkyon_distribution.dart';
import 'package:halkyone_halkyon_server/src/distribution/read_slots.dart';
import 'package:halkyone_halkyon_server/src/federation/federation_config.dart';
import 'package:halkyone_halkyon_server/src/federation/public_studysets.dart';
import 'package:halkyone_halkyon_server/src/feedback/feedback_elsewhere.dart'
    show answerForSuggestedFile, suggestionsFolder;
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:halkyone_halkyon_server/src/publish/release_repository.dart';
import 'package:halkyone_halkyon_server/src/publish/release_tags.dart';
import 'package:serverpod/serverpod.dart';

final _reads = ReadSlots();

/// How much one network may ask of what costs no reading of a repository, or
/// that isn't there: an index asks for every studyset here once a day.
final _limit = VisitorLimit(
  const SenderLimit(burst: 2000, perMinute: 600),
  visitorOf: networkOf,
);

/// What an instance answers to one asking for a release.
typedef ReleaseAnswer = ({int status, Uint8List body, bool isJson});

/// What the addresses of the studysets published on [pod] start with.
String hostHere(Serverpod pod) => authorityOf(
  federatesOn(pod)
      ? HalkyoneFederation.of(pod).addresses.origin
      : webOrigin(pod),
);

ReleaseAnswer _json(Object? json) =>
    (status: 200, body: utf8.encode(jsonEncode(json)), isJson: true);

ReleaseAnswer _none(int status) =>
    (status: status, body: Uint8List(0), isJson: true);

/// Answers another instance asking for a studyset published here, at [path]
/// below `/studysets/v1/` (see `release_document.dart`): only one everyone
/// may see (`publicStudysetNamed`). Which of absent, hidden and withdrawn it
/// is can't be told apart. Nobody has to sign in, or say who asks. The files
/// of suggestions written here on another instance's studysets are below it
/// too (`suggestions/<id>/<sha256>`).
Future<ReleaseAnswer> answerForRelease(
  Session session,
  List<String> path,
) async {
  if (path case [suggestionsFolder, final id, final sha256]) {
    final file = await answerForSuggestedFile(session, id, sha256);
    return file == null ? _none(404) : (status: 200, body: file, isJson: false);
  }
  if (path.length < 3 || path[1] != 's' || !federatesOn(session.serverpod)) {
    return _none(404);
  }
  final host = hostHere(session.serverpod);
  if (path[0].toLowerCase() != host) {
    // This instance hands on nobody else's.
    return _none(404);
  }
  final studyset = await publicStudysetNamed(session, path[2]);
  if (studyset == null || studyset.isGone) {
    return _none(404);
  }
  final address = StudysetAddress(host, studyset.part.name);
  if (studyset.above.firstOrNull case final top?) {
    return path.length == 3
        ? _json(
            ReleaseListing(
              address: address,
              within: StudysetAddress(host, top.name),
            ).toJson(),
          )
        : _none(404);
  }
  if (path.length == 3) {
    return _json((await _listing(session, studyset, address)).toJson());
  }
  final version = int.tryParse(path[3]);
  // SELECT … FROM "studyset_release"
  //   WHERE "publishedStudysetId" = $1 AND "version" = $2
  final release = version == null
      ? null
      : await StudysetRelease.db.findFirstRow(
          session,
          where: (t) =>
              t.publishedStudysetId.equals(studyset.published.id) &
              t.version.equals(version),
        );
  if (release == null) {
    return _none(404);
  }
  return await _reads.read(
        networkOf(session),
        () => _read(session, studyset, address, release, path.sublist(4)),
      ) ??
      _none(503);
}

Future<ReleaseAnswer> _read(
  Session session,
  PublicStudyset studyset,
  StudysetAddress address,
  StudysetRelease release,
  List<String> path,
) async {
  final repository = repositoryOf(studyset.published.publicId);
  switch (path) {
    case []:
      return (
        status: 200,
        body: utf8.encode(
          await releaseContentsOf(
            session,
            studyset.published,
            address,
            release,
          ),
        ),
        isJson: true,
      );
    case ['bundles', final each]:
      final number = int.tryParse(each);
      if (number == null || number < 0) {
        return _none(404);
      }
      final (:items, total: _) = await repository.readJsonPart(
        release.version,
        start: number * bundleSize,
        count: bundleSize,
      );
      return items.isEmpty
          ? _none(404)
          : (status: 200, body: utf8.encode(bundleOf(items)), isJson: true);
    case ['files', final sha256] when isSha256(sha256):
      try {
        return (
          status: 200,
          body: await repository.readFile(
            release.version,
            '$filesFolder$sha256',
          ),
          isJson: false,
        );
      } on ProcessException {
        return _none(404);
      }
    default:
      return _none(404);
  }
}

/// The releases of [studyset], published here at [address].
Future<ReleaseListing> _listing(
  Session session,
  PublicStudyset studyset,
  StudysetAddress address,
) async {
  final published = studyset.published;
  // SELECT … FROM "studyset_release" WHERE "publishedStudysetId" = $1
  //   ORDER BY "version" DESC
  final releases = await StudysetRelease.db.find(
    session,
    where: (t) => t.publishedStudysetId.equals(published.id),
    orderBy: (t) => t.version.desc(),
  );
  final tags = await releaseTagsByVersion(session, published.id!);
  return ReleaseListing(
    address: address,
    author: (
      address: '${studyset.author.handle}@${address.host}',
      name: studyset.author.displayName,
    ),
    releases: [
      for (final release in releases)
        ListedRelease(
          version: release.version,
          releasedAt: release.releasedAt,
          license: release.license,
          notes: release.notes,
          tags: tags[release.version] ?? const [],
          counts: _countsOf(release),
        ),
    ],
  );
}

ReleaseCounts _countsOf(StudysetRelease release) => (
  studysets: release.studysetCount,
  cards: release.cardCount,
  notes: release.noteCount,
  paths: release.pathCount,
  pdfs: release.pdfCount,
);

/// What [release] of [published], at [address], holds, by hash
/// (`ReleaseDocument`, as its JSON): made at the first asking and the same
/// ever after.
Future<String> releaseContentsOf(
  Session session,
  PublishedStudyset published,
  StudysetAddress address,
  StudysetRelease release,
) async {
  // SELECT … FROM "release_contents"
  //   WHERE "publishedStudysetId" = $1 AND "version" = $2
  Future<ReleaseContents?> kept() => ReleaseContents.db.findFirstRow(
    session,
    where: (t) =>
        t.publishedStudysetId.equals(published.id) &
        t.version.equals(release.version),
  );
  if (await kept() case final contents?) {
    return contents.document;
  }
  final repository = repositoryOf(published.publicId);
  final sizes = await repository.sizes(release.version);
  final content = await repository.readJson(release.version);
  final document = ReleaseDocument.of(
    ReleaseAbout(
      address: address,
      version: release.version,
      releasedAt: release.releasedAt,
      notes: release.notes,
      title: release.title,
      secondaryTitle: release.secondaryTitle,
      description: release.description,
      frontLanguage: release.frontLanguage,
      backLanguage: release.backLanguage,
      license: release.license,
      licenseHolder: release.licenseHolder,
      licenseYear: release.licenseYear,
      basedOn: release.basedOn,
      colorName: release.colorName,
      counts: _countsOf(release),
    ),
    [
      for (final MapEntry(key: path, value: size) in sizes.entries)
        (
          path: path,
          size: size,
          sha256: path.startsWith(filesFolder)
              ? path.substring(filesFolder.length)
              : '${sha256.convert(utf8.encode(content[path]!))}',
        ),
    ],
  );
  // INSERT INTO "release_contents" (…) VALUES (…) ON CONFLICT DO NOTHING
  await ReleaseContents.db.insert(session, [
    ReleaseContents(
      publishedStudysetId: published.id!,
      version: release.version,
      document: jsonEncode(document.toJson()),
    ),
  ], ignoreConflicts: true);
  // Another asking at the same time may have been first.
  return (await kept())!.document;
}

/// Serves [answerForRelease] on [pod]'s web server, at `/studysets/v1/…`,
/// which Caddy forwards there (`instance/caddy/halkyon.caddy`).
void addReleaseRoute(Serverpod pod) {
  if (pod.config.webServer == null) {
    return;
  }
  pod.webServer.addRoute(_ReleaseRoute(), '/$releasesPath/**');
}

class _ReleaseRoute extends Route {
  _ReleaseRoute() : super(methods: {Method.get, Method.head});

  @override
  Future<Result> handleCall(Session session, Request request) {
    final path = request.url.pathSegments.skip(2).toList();
    // A studyset has thousands of files maybe, had one by one: how many at a
    // time is what holds those ([ReadSlots]).
    final isPart = path.length == 6;
    return _limit.hold(
      session,
      () => _answer(session, path),
      isFree: (answer) => isPart && answer.statusCode == 200,
    );
  }

  Future<Response> _answer(Session session, List<String> path) async {
    final answer = await answerForRelease(session, path);
    return Response(
      answer.status,
      body: Body.fromData(
        answer.body,
        mimeType: answer.isJson ? MimeType.json : MimeType.octetStream,
      ),
      headers: Headers.fromMap({
        // People's files, on the instance's own domain: nothing to be shown.
        'content-security-policy': ["default-src 'none'"],
        'x-content-type-options': ['nosniff'],
        if (!answer.isJson) 'content-disposition': ['attachment'],
        if (answer.status == 503) ...{
          HttpHeaders.retryAfterHeader: ['5'],
          HttpHeaders.cacheControlHeader: ['no-store'],
        } else
          // Short, as its author may withdraw it.
          HttpHeaders.cacheControlHeader: ['public, max-age=60'],
      }),
    );
  }
}
