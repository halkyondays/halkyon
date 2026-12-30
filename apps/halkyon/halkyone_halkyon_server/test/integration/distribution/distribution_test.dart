import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';
import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_federation/testing.dart';
import 'package:halkyone_federation_server/federation.dart';
import 'package:halkyone_federation_server/halkyone_federation_server.dart'
    show FederationBlockedDomain, FederationIdentity;
import 'package:halkyone_halkyon_distribution/halkyone_halkyon_distribution.dart';
import 'package:halkyone_halkyon_server/src/asset/asset_endpoint.dart';
import 'package:halkyone_halkyon_server/src/distribution/elsewhere.dart';
import 'package:halkyone_halkyon_server/src/distribution/index_notice.dart';
import 'package:halkyone_halkyon_server/src/distribution/release_serving.dart';
import 'package:halkyone_halkyon_server/src/distribution/studyset_sources.dart';
import 'package:halkyone_halkyon_server/src/federation/federation_config.dart';
import 'package:halkyone_halkyon_server/src/federation/halkyon_federation.dart';
import 'package:halkyone_halkyon_server/src/federation/studyset_page.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart' hide Note;
import 'package:halkyone_halkyon_server/src/publish/release_repository.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:serverpod_offline_sync_server/serverpod_offline_sync_server.dart';
import 'package:test/test.dart';

import '../support/auth_fixtures.dart';
import '../support/sync_database.dart';
import '../test_tools/serverpod_test_tools.dart';

ByteData _json(Map<String, Object?> json) =>
    ByteData.sublistView(utf8.encode(jsonEncode(json)));

ReleasedFile _file(String path, List<int> bytes) => (
  path: path,
  size: bytes.length,
  sha256: '${sha256.convert(bytes)}',
);

/// Another instance, `other.example`, giving out `nihongo-ab23`.
final class _Other {
  static const address = StudysetAddress('other.example', 'nihongo-ab23');

  /// Each version's JSON files and files, and its licence.
  final releases =
      <
        int,
        ({Map<String, String> json, List<List<int>> files, String license})
      >{};

  /// What it answers in place of the truth, by the path below the address.
  final instead = <String, HttpAnswer>{};

  /// Every path asked for below the address.
  final asked = <String>[];

  void release(
    int version, {
    Map<String, String> cards = const {'a': 'one'},
    List<List<int>> files = const [],
    String license = 'CC-BY-4.0',
    String? inner,
  }) => releases[version] = (
    json: {
      'studyset.json': jsonEncode({
        'id': 'root',
        'payload': {'title': 'Nihongo', 'license': license},
      }),
      if (inner != null)
        'inside/studyset.json': jsonEncode({
          'id': 'inside',
          'payload': {'title': 'Bunpou', 'license': inner},
        }),
      for (final MapEntry(:key, :value) in cards.entries)
        'cards/$key.json': jsonEncode({
          'id': key,
          'payload': {'back': value},
        }),
    },
    files: files,
    license: license,
  );

  ReleaseDocument document(int version, {StudysetAddress at = address}) {
    final release = releases[version]!;
    return ReleaseDocument.of(
      ReleaseAbout(
        address: at,
        version: version,
        releasedAt: DateTime.utc(2026, 12, version),
        notes: 'Release $version',
        title: 'Nihongo',
        license: release.license,
        counts: (
          studysets: 1,
          cards: release.json.length - 1,
          notes: 0,
          paths: 0,
          pdfs: 0,
        ),
      ),
      [
        for (final MapEntry(:key, :value) in release.json.entries)
          _file(key, utf8.encode(value)),
        for (final bytes in release.files)
          _file('files/${sha256.convert(bytes)}', bytes),
      ],
    );
  }

  static HttpAnswer json(Object? json) =>
      HttpAnswer.json(json, contentType: 'application/json');

  Future<HttpAnswer> answer(HttpMessage request) async {
    final base = '/$releasesPath/$address';
    if (request.uri.path == '/$releasesPath/other.example/s/bunpou-cd45') {
      return json(
        const ReleaseListing(
          address: StudysetAddress('other.example', 'bunpou-cd45'),
          within: address,
        ).toJson(),
      );
    }
    if (!request.uri.path.startsWith(base)) {
      return HttpAnswer(404);
    }
    final path = request.uri.path.substring(base.length);
    asked.add(path);
    if (instead[path] case final answer?) {
      return answer;
    }
    final segments = path.split('/').skip(1).toList();
    if (segments.isEmpty) {
      return releases.isEmpty
          ? HttpAnswer(404)
          : json(
              ReleaseListing(
                address: address,
                author: (address: 'emi@other.example', name: 'Emi'),
                releases: [
                  for (final version in releases.keys)
                    ListedRelease(
                      version: version,
                      releasedAt: DateTime.utc(2026, 12, version),
                      license: releases[version]!.license,
                      notes: 'Release $version',
                      tags: ['Tag $version'],
                      counts: document(version).about.counts,
                    ),
                ],
              ).toJson(),
            );
    }
    final version = int.parse(segments[0]);
    final release = releases[version];
    if (release == null) {
      return HttpAnswer(404);
    }
    switch (segments.sublist(1)) {
      case []:
        return json(document(version).toJson());
      case ['bundles', final number]:
        return HttpAnswer(
          200,
          body: utf8.encode(
            bundleOf({
              for (final file in document(version).bundle(int.parse(number)))
                file.path: release.json[file.path]!,
            }),
          ),
        );
      case ['files', final hash]:
        return HttpAnswer(
          200,
          body: Uint8List.fromList(
            release.files.firstWhere(
              (bytes) => '${sha256.convert(bytes)}' == hash,
            ),
          ),
        );
    }
    return HttpAnswer(404);
  }
}

void main() {
  withServerpod(
    'Distribution',
    (sessionBuilder, endpoints) {
      late Session session;
      late Serverpod pod;
      late TestNetwork network;
      late _Other other;
      late UuidValue ada;

      final people = <UuidValue>{};

      setUpAll(() {
        useHalkyonBase(sessionBuilder);
        session = sessionBuilder.build();
        pod = session.serverpod;
        network = TestNetwork();
        useFederation(pod, federates: true);
        setUpFederation(
          pod,
          origin: Uri.parse('https://halkyon.example'),
          transport: network,
        );
        addReleaseRoute(pod);
        addStudysetPageRoute(pod);
        SourceClient.use(pod, network);
      });

      setUp(() async {
        Serverpod.instance.initializeOfflineSync(syncTables: syncTables);
        useHalkyonBase(sessionBuilder);
        useFederation(pod, federates: true);
        StudysetSources.use(pod, StudysetSources.from(null));
        session = sessionBuilder.build();
        repositoriesFolder = await Directory.systemTemp.createTemp('repos-');
        other = _Other();
        network
          ..sent.clear()
          ..hosts.clear()
          ..hosts['other.example'] = other.answer;
        ada = (await AuthServices.instance.authUsers.create(
          session,
          scopes: {identified},
        )).id;
        people.add(ada);
        await saveProfile(session, ada, handle: 'ada', displayName: 'Ada L.');
      });

      tearDown(() async {
        useFederation(pod, federates: true);
        for (final person in people) {
          await deletePerson(session, person);
        }
        people.clear();
        await ElsewhereStudyset.db.deleteWhere(
          session,
          where: (t) => t.id.notEquals(null),
        );
        await FederationBlockedDomain.db.deleteWhere(
          session,
          where: (t) => t.id.notEquals(null),
        );
        await FederationIdentity.db.deleteWhere(
          session,
          where: (t) => t.id.notEquals(null),
        );
        await repositoriesFolder.delete(recursive: true);
        repositoriesFolder = null;
      });

      Future<void> startWebServer() async {
        if (!pod.webServer.running) {
          await pod.webServer.start();
        }
      }

      TestSessionBuilder signedIn(UuidValue person) => sessionBuilder.copyWith(
        authentication: AuthenticationOverride.authenticationInfo(
          person.uuid,
          {identified},
        ),
      );

      Future<ExploreEntry> find(
        String address, {
        bool fresh = true,
        UuidValue? by,
      }) => endpoints.explore.find(signedIn(by ?? ada), address, fresh: fresh);

      Future<Map<String, String>> contentOf(
        ExploreEntry entry, {
        int? version,
      }) async {
        final items = <String, String>{};
        while (true) {
          final part = await endpoints.explore.releasePart(
            signedIn(ada),
            entry.publicId,
            version: version,
            offset: items.length,
            count: 500,
          );
          for (final item in part.items) {
            items[item.path] = item.json;
          }
          if (part.items.isEmpty || items.length >= part.total) {
            return items;
          }
        }
      }

      Future<Uint8List> fileOf(ExploreEntry entry, List<int> bytes) async =>
          Uint8List.sublistView(
            await endpoints.explore.file(
              signedIn(ada),
              entry.publicId,
              entry.version,
              '${sha256.convert(bytes)}',
            ),
          );

      Matcher refused(ElsewhereRefusal reason) => throwsA(
        isA<ElsewhereRefusedException>().having(
          (error) => error.reason,
          'reason',
          reason,
        ),
      );

      const nihongo = 'https://other.example/s/nihongo-ab23';

      group('What is published here', () {
        final image = utf8.encode('an image');

        /// Ada's Japanese with Grammar in it, published; returns Japanese's id
        /// and what it is published as.
        Future<({UuidValue studyset, Publication publication})> publish({
          bool isVisible = true,
        }) async {
          if (isVisible) {
            await endpoints.federation.choose(signedIn(ada), true);
          }
          final studyset = await asPerson(session, ada, (transaction) async {
            Future<UuidValue> insert(String title, {UuidValue? inside}) async =>
                (await Studyset.db.insertRow(
                  session,
                  Studyset(
                    parentId: inside,
                    position: 'a0',
                    payload: _json({
                      'schemaVersion': 4,
                      'title': title,
                      if (inside == null) 'license': 'CC-BY-4.0',
                    }),
                  ),
                  transaction: transaction,
                )).id!;
            final japanese = await insert('Japanese');
            final grammar = await insert('Grammar', inside: japanese);
            final asset = (await Asset.db.insertRow(
              session,
              Asset(
                sha256: '${sha256.convert(image)}',
                mimeType: 'image/png',
                byteSize: image.length,
                payload: _json({'schemaVersion': 1, 'fileName': 'a.png'}),
              ),
              transaction: transaction,
            )).id!;
            final card = await Card.db.insertRow(
              session,
              Card(studysetId: grammar, position: 'a0'),
              transaction: transaction,
            );
            await CardRevision.db.insertRow(
              session,
              CardRevision(
                cardId: card.id!,
                parents: [],
                authorId: ada,
                payload: _json({
                  'schemaVersion': 8,
                  'type': 'vocabulary',
                  'front': {'image': 'asset:${asset.uuid}'},
                  'back': 'つもり',
                }),
              ),
              transaction: transaction,
            );
            return japanese;
          });
          await session.storage.storeFile(
            storageId: assetStorage,
            path: assetPath(ada, '${sha256.convert(image)}'),
            byteData: ByteData.sublistView(Uint8List.fromList(image)),
          );
          return (
            studyset: studyset,
            publication: await endpoints.publish.publish(
              signedIn(ada),
              studyset,
              'japanese',
              'The first.',
            ),
          );
        }

        Future<String> nameOf(String title) async =>
            (await PublishedPart.db.find(
              session,
              where: (t) => t.title.equals(title),
            )).single.name;

        Future<ReleaseAnswer> ask(String path) => answerForRelease(
          sessionBuilder.build(),
          path.split('/'),
        );

        test('is had by another instance whole, to learn from as what is '
            'published there', () async {
          final (:studyset, :publication) = await publish();
          final name = await nameOf('Japanese');
          final here = await contentOf(
            (await endpoints.explore.list(
              signedIn(ada),
              ExploreQuery(),
            )).single,
          );
          // This instance as others see it, asked by itself as another one,
          // which it is to itself while it doesn't federate.
          network.hosts['halkyon.example'] = (request) async {
            useFederation(pod, federates: true);
            try {
              final answer = await answerForRelease(
                sessionBuilder.build(),
                request.uri.pathSegments.skip(2).toList(),
              );
              return HttpAnswer(answer.status, body: answer.body);
            } finally {
              useFederation(pod, federates: false);
            }
          };
          useFederation(pod, federates: false);

          final entry = await find('halkyon.example/s/$name');
          expect(entry.title, 'Japanese');
          expect(entry.location, 'halkyon.example/s/$name');
          expect(entry.elsewhere, 'halkyon.example');
          expect(entry.handle, 'ada@halkyon.example');
          expect(entry.displayName, 'Ada L.');
          expect((entry.version, entry.notes), (1, 'The first.'));
          expect((entry.studysetCount, entry.cardCount), (2, 1));
          expect(entry.publicId, isNot(publication.publicId));
          expect(await contentOf(entry), here);
          expect(await fileOf(entry, image), image);
          // Asked for Grammar, Japanese is found: a studyset is had whole.
          final inner = await nameOf('Grammar');
          expect(
            (await find('halkyon.example/s/$inner')).publicId,
            entry.publicId,
          );
          // Nothing says who asked.
          for (final request in network.sent) {
            expect(request.headers.keys, isNot(contains('authorization')));
            expect('${request.uri}', isNot(contains(ada.uuid)));
            expect(request.headers.toString(), isNot(contains('ada')));
          }
          expect(studyset, isNotNull);
        });

        test('has one hash, whatever changes around it', () async {
          await publish();
          final path = 'halkyon.example/s/${await nameOf('Japanese')}/1';
          final before = (await ask(path)).body;
          await saveProfile(session, ada, handle: 'ada', displayName: 'Ada');
          await ReleaseContents.db.deleteWhere(
            session,
            where: (t) => t.id.notEquals(null),
          );
          expect((await ask(path)).body, before);
        });

        test('is told to the indexes as it is released and withdrawn, if its '
            'author is visible', () async {
          final keys = await Ed25519KeyPair.generate();
          StudysetSources.use(
            pod,
            StudysetSources.from(
              'index.example,direct',
              sums: 'sums.example+${keys.multikey}',
            ),
          );
          List<String> told() => [
            for (final request in network.sent)
              if (request.uri.path.startsWith('/$releasesPath/'))
                '${request.uri}',
          ];
          Future<void> notice() async => await noticeIndexes(
            sessionBuilder.build(),
            (await PublishedStudyset.db.find(session)).single,
          );
          await publish(isVisible: false);
          await notice();
          expect(told(), isEmpty);
          await endpoints.federation.choose(signedIn(ada), true);
          await notice();
          final address = 'halkyon.example/s/${await nameOf('Japanese')}';
          expect(told(), [
            'https://index.example/$releasesPath/$address',
            'https://sums.example/$releasesPath/$address',
          ]);
          for (final request in network.sent) {
            expect('${request.uri} ${request.headers}', isNot(contains('ada')));
          }
        });

        test('is found here by its address too, as the one it is', () async {
          final (studyset: _, :publication) = await publish();
          final entry = await find(
            'https://halkyon.example/s/${await nameOf('Grammar')}',
          );
          expect(entry.publicId, publication.publicId);
          expect(entry.elsewhere, isNull);
          expect(network.sent, isEmpty);
        });

        test('is given to nobody unless its author is visible in the '
            'fediverse, nor once withdrawn', () async {
          final (:studyset, publication: _) = await publish(isVisible: false);
          final name = await nameOf('Japanese');
          Future<List<int>> statuses() async => [
            for (final path in [
              '',
              '/1',
              '/1/bundles/0',
              '/1/files/${sha256.convert(image)}',
            ])
              (await ask('halkyon.example/s/$name$path')).status,
          ];
          expect(await statuses(), everyElement(404));
          await endpoints.federation.choose(signedIn(ada), true);
          expect(await statuses(), everyElement(200));
          await endpoints.federation.choose(signedIn(ada), false);
          expect(await statuses(), everyElement(404));
          await endpoints.federation.choose(signedIn(ada), true);
          useFederation(pod, federates: false);
          expect(await statuses(), everyElement(404));
          useFederation(pod, federates: true);
          await endpoints.publish.withdraw(signedIn(ada), studyset);
          expect(await statuses(), everyElement(404));
        });

        test('answers nothing it has not, and for nobody else', () async {
          await publish();
          final name = await nameOf('Japanese');
          for (final path in [
            'other.example/s/$name',
            'halkyon.example/s/nothing-2345',
            'halkyon.example/x/$name',
            'halkyon.example/s/$name/2',
            'halkyon.example/s/$name/0',
            'halkyon.example/s/$name/x',
            'halkyon.example/s/$name/1/bundles/1',
            'halkyon.example/s/$name/1/bundles/-1',
            'halkyon.example/s/$name/1/files/${'0' * 64}',
            'halkyon.example/s/$name/1/files/studyset.json',
            'halkyon.example/s/$name/1/files/..',
            'halkyon.example/s/$name/1/more',
            'halkyon.example/s/${await nameOf('Grammar')}/1',
            'halkyon.example',
          ]) {
            expect((await ask(path)).status, 404, reason: path);
          }
        });

        test('is given to who asks for too much later, and to others '
            'now', () async {
          await publish();
          final name = await nameOf('Japanese');
          await startWebServer();
          HttpClient at(String address) {
            final client = HttpClient()
              ..maxConnectionsPerHost = 20
              ..connectionFactory = (uri, _, _) => Socket.startConnect(
                InternetAddress.loopbackIPv4,
                uri.port,
                sourceAddress: address,
              );
            addTearDown(() => client.close(force: true));
            return client;
          }

          final nosy = at('127.0.0.2');
          final other = at('127.0.0.3');
          Future<int> ask(HttpClient client, String path) async {
            final answer = await (await client.getUrl(
              Uri.parse('http://localhost:${pod.webServer.port}$path'),
            )).close();
            await answer.drain<void>();
            return answer.statusCode;
          }

          final release = '/studysets/v1/halkyon.example/s/$name';
          for (final (path, most) in [
            ('/s/none', 600),
            ('/studysets/v1/none', 2000),
          ]) {
            final answers = <int>[];
            while (answers.length < most + 100) {
              answers.addAll(
                await [for (var i = 0; i < 100; i++) ask(nosy, path)].wait,
              );
            }
            expect(answers.take(most), everyElement(404), reason: path);
            expect(answers, contains(429), reason: path);
          }
          expect(await ask(other, '/s/none'), 404);
          expect(await ask(other, release), 200);
        });

        test('is served over HTTP, a file never to be shown', () async {
          await publish();
          final name = await nameOf('Japanese');
          await startWebServer();
          final client = HttpClient();
          addTearDown(() => client.close(force: true));
          Future<HttpClientResponse> get(String path) async =>
              await (await client.getUrl(
                Uri.parse(
                  'http://localhost:${pod.webServer.port}'
                  '/studysets/v1/halkyon.example/s/$name$path',
                ),
              )).close();
          final listing = await get('');
          expect(listing.statusCode, 200);
          expect(
            ReleaseListing.read(
              await listing.transform(utf8.decoder).join(),
            ).releases.single.version,
            1,
          );
          final file = await get('/1/files/${sha256.convert(image)}');
          expect(file.statusCode, 200);
          expect(
            file.headers.contentType?.mimeType,
            'application/octet-stream',
          );
          expect(file.headers.value('x-content-type-options'), 'nosniff');
          expect(file.headers.value('content-disposition'), 'attachment');
          expect(await file.expand((chunk) => chunk).toList(), image);
          final none = await get('/2');
          expect(none.statusCode, 404);
          await none.drain<void>();
        });
      });

      group('An index', () {
        const address = StudysetAddress('other.example', 'nihongo-ab23');
        late Ed25519KeyPair keys;
        late Map<int, String> sums;
        late List<String> asked;

        /// Has the operator trust the index, which says [sums].
        void trust({Ed25519KeyPair? key, String sources = 'direct'}) =>
            StudysetSources.use(
              pod,
              StudysetSources.from(
                sources,
                sums: 'index.example+${(key ?? keys).multikey}',
              ),
            );

        setUp(() async {
          keys = await Ed25519KeyPair.generate();
          sums = {};
          asked = [];
          network.hosts['index.example'] = (request) async {
            asked.add(request.uri.path);
            final version = int.tryParse(request.uri.pathSegments.last);
            final hash = sums[version];
            return hash == null || request.uri.pathSegments.first != 'sums'
                ? HttpAnswer(404)
                : _Other.json(
                    (await ReleaseSum.sign(
                      index: 'index.example',
                      keys: keys,
                      address: address,
                      version: version!,
                      hash: hash,
                    )).toJson(),
                  );
          };
          other.release(1);
        });

        Future<ElsewhereRelease> pin() async =>
            (await ElsewhereRelease.db.find(session)).single;

        Future<int> check() => checkSums(session, now: clock.now());

        test('vouches for a release as it is first fetched', () async {
          trust();
          sums[1] = other.document(1).hash;
          await find(nihongo);
          expect((await pin()).vouchedAt, isNotNull);
          expect(asked, ['/sums/v1/$address/1']);
          // Once is enough.
          expect(await check(), 0);
          await contentOf(await find(nihongo));
          expect(asked, hasLength(1));
        });

        test('that says another hash has the release refused, and nothing '
            'kept of it', () async {
          trust();
          sums[1] = 'sha256:${'0' * 64}';
          await expectLater(
            find(nihongo),
            refused(ElsewhereRefusal.changed),
          );
          expect(await ElsewhereRelease.db.find(session), isEmpty);
          expect(
            [
              for (final each in repositoriesFolder.listSync(recursive: true))
                if (each is File) each.path,
            ],
            isEmpty,
          );
        });

        test("that can't say has it taken, and is asked again later, when "
            'another hash still refuses it', () async {
          trust();
          final entry = await find(nihongo);
          expect((await pin()).vouchedAt, isNull);
          expect(await check(), 0);
          sums[1] = 'sha256:${'0' * 64}';
          expect(await check(), 1);
          await expectLater(
            contentOf(entry),
            refused(ElsewhereRefusal.changed),
          );
          await expectLater(
            find(nihongo),
            refused(ElsewhereRefusal.changed),
          );
          // Its word counts while the operator takes it.
          StudysetSources.use(pod, StudysetSources.from(null));
          expect(await contentOf(entry), other.releases[1]!.json);
          trust();
          // And it may put itself right.
          sums[1] = other.document(1).hash;
          expect(await check(), 0);
          expect((await pin()).contradictedAt, isNull);
          expect(await contentOf(entry), other.releases[1]!.json);
        });

        test("whose word isn't signed with the key the operator named says "
            'nothing', () async {
          trust(key: await Ed25519KeyPair.generate());
          sums[1] = 'sha256:${'0' * 64}';
          await find(nihongo);
          expect((await pin()).vouchedAt, isNull);
          expect(await check(), 0);
          expect((await pin()).contradictedAt, isNull);
        });

        test('is asked for nothing unless the operator says so', () async {
          await find(nihongo);
          expect(await check(), 0);
          expect(asked, isEmpty);
        });

        test('gives a release in the place of its instance, or that one is '
            'asked', () async {
          trust(sources: 'index.example,direct');
          final entry = await find(nihongo);
          expect(asked.first, '/$releasesPath/$address');
          expect(await contentOf(entry), other.releases[1]!.json);
          other.asked.clear();
          network.hosts['index.example'] = other.answer;
          network.hosts.remove('other.example');
          other.release(2);
          await ElsewhereStudyset.db.deleteWhere(
            session,
            where: (t) => t.id.notEquals(null),
          );
          expect((await find(nihongo)).version, 2);
        });
      });

      group('Searching the index', () {
        late List<Uri> searched;
        late Object? answer;
        late int status;

        /// What an index lists of [address], by default as it should.
        Map<String, Object?> listed(
          String address, {
          String title = 'Nihongo',
        }) => {
          'address': address,
          'title': title,
          'author': {'address': 'emi@other.example', 'name': 'Emi'},
          'version': 2,
          'releasedAt': '2026-12-02T00:00:00.000Z',
          'frontLanguage': 'ja',
          'license': 'CC-BY-4.0',
          'counts': {
            'studysets': 1,
            'cards': 3,
            'notes': 0,
            'paths': 0,
            'pdfs': 0,
          },
        };

        Future<ElsewherePage> search({
          ExploreQuery? query,
          UuidValue? by,
        }) => endpoints.explore.elsewhere(
          signedIn(by ?? ada),
          query ?? ExploreQuery(text: '', offset: 0),
        );

        Matcher refused(ElsewhereRefusal reason) => throwsA(
          isA<ElsewhereRefusedException>().having(
            (it) => it.reason,
            'reason',
            reason,
          ),
        );

        setUp(() {
          StudysetSources.use(
            pod,
            StudysetSources.from('index.example,direct'),
          );
          searched = [];
          status = 200;
          answer = {
            'total': 1,
            'studysets': [listed('${_Other.address}')],
          };
          network.hosts['index.example'] = (request) async {
            if (request.uri.path != '/search/v1') {
              return HttpAnswer(404);
            }
            searched.add(request.uri);
            return HttpAnswer(status, body: utf8.encode(jsonEncode(answer)));
          };
        });

        test('finds studysets of other instances, for who then asks for one '
            'to add', () async {
          final page = await search(
            query: ExploreQuery(
              text: ' nihon & go ',
              frontLanguage: 'ja',
              backLanguage: 'no language',
              withCards: true,
              withPdfs: true,
              adaptable: true,
              license: 'CC-BY-4.0',
              offset: 0,
            ),
          );
          expect(searched.single.path, '/search/v1');
          expect(searched.single.queryParameters, {
            'q': 'nihon & go',
            'front': 'ja',
            'with': 'cards,pdfs',
            'adaptable': '1',
            'license': 'CC-BY-4.0',
          });
          final found = page.studysets.single;
          expect(found.title, 'Nihongo');
          expect(found.location, '${_Other.address}');
          expect(found.elsewhere, 'other.example');
          expect(found.handle, 'emi@other.example');
          expect(found.cardCount, 3);
          expect(page.next, isNull);
          // The index alone was asked, and nothing is kept of what it said.
          expect(other.asked, isEmpty);
          expect(await ElsewhereStudyset.db.count(session), 0);

          other.release(1);
          final had = await endpoints.explore.find(
            signedIn(ada),
            found.location,
            fresh: true,
          );
          expect(had.publicId, found.publicId);
          expect(had.version, 1);
        });

        test('goes on where it left off, whatever was left out', () async {
          answer = {
            'total': 5,
            'studysets': [
              listed('${_Other.address}'),
              // One of this instance's, in Explore already.
              listed('halkyon.example/s/japanese-x7k2'),
              {'title': 'Nothing of the kind'},
            ],
          };
          final page = await search();
          expect(page.studysets, hasLength(1));
          expect(page.next, 3);
          await search(query: ExploreQuery(text: '', offset: 3));
          expect(searched.last.queryParameters, {'offset': '3'});
        });

        test('leaves out servers an operator blocked, and those below '
            'them', () async {
          answer = {
            'total': 2,
            'studysets': [
              listed('${_Other.address}'),
              listed('sub.bad.example/s/x-ab23'),
            ],
          };
          await FederationBlockedDomain.db.insertRow(
            session,
            FederationBlockedDomain(
              domain: 'bad.example',
              createdAt: DateTime.now().toUtc(),
            ),
          );
          final page = await search();
          expect(page.studysets.map((each) => each.elsewhere), [
            'other.example',
          ]);
        });

        test('is only for who signed in, where the operator names an '
            'index', () async {
          expect(await endpoints.explore.index(signedIn(ada)), 'index.example');
          await expectLater(
            endpoints.explore.elsewhere(
              sessionBuilder,
              ExploreQuery(text: '', offset: 0),
            ),
            throwsA(isA<ServerpodUnauthenticatedException>()),
          );
          await expectLater(
            endpoints.explore.index(sessionBuilder),
            throwsA(isA<ServerpodUnauthenticatedException>()),
          );
          for (final sources in [null, 'direct', 'off']) {
            StudysetSources.use(pod, StudysetSources.from(sources));
            expect(await endpoints.explore.index(signedIn(ada)), isNull);
            await expectLater(search(), refused(ElsewhereRefusal.notOffered));
          }
          expect(searched, isEmpty);
        });

        test('says so where the index does not answer, or something '
            'else', () async {
          answer = ['Hello'];
          await expectLater(search(), refused(ElsewhereRefusal.notReached));
          status = 500;
          await expectLater(search(), refused(ElsewhereRefusal.notReached));
          network.hosts.remove('index.example');
          await expectLater(search(), refused(ElsewhereRefusal.notReached));
        });

        test('has an end for who asks for more than anybody needs', () async {
          for (var i = 0; i < 600; i++) {
            await search();
          }
          await expectLater(search(), refused(ElsewhereRefusal.tooOften));
        });
      });

      group('A studyset of another instance', () {
        test("is in nobody's Explore, though somebody asked for it", () async {
          other.release(1);
          await find(nihongo);
          expect(
            await endpoints.explore.list(signedIn(ada), ExploreQuery()),
            isEmpty,
          );
          expect(await endpoints.explore.licenses(signedIn(ada)), isEmpty);
        });

        test('is had in bundles, each fetched once for everybody', () async {
          other.release(
            1,
            cards: {
              for (var i = 0; i < 1100; i++) 'c${'$i'.padLeft(4, '0')}': '$i',
            },
          );
          final entry = await find(nihongo);
          final content = await contentOf(entry);
          expect(content, hasLength(1101));
          expect(content, other.releases[1]!.json);
          // From anywhere, not only where a bundle starts.
          final part = await endpoints.explore.releasePart(
            signedIn(ada),
            entry.publicId,
            offset: 498,
            count: 4,
          );
          expect(
            [for (final item in part.items) item.path],
            [for (var i = 498; i < 502; i++) 'cards/c0$i.json'],
          );
          await contentOf(entry);
          expect(
            other.asked,
            ['', '/1', '/1/bundles/0', '/1/bundles/1', '/1/bundles/2'],
          );
        });

        test('lists its releases with their tags, and has each', () async {
          other
            ..release(1)
            ..release(2, cards: {'a': 'two'});
          final entry = await find(nihongo);
          expect(entry.version, 2);
          final releases = await endpoints.explore.releases(
            signedIn(ada),
            entry.publicId,
          );
          expect([for (final each in releases) each.version], [2, 1]);
          expect(releases.first.tags, ['Tag 2']);
          expect(
            (await contentOf(entry, version: 1))['cards/a.json'],
            contains('one'),
          );
          await expectLater(
            contentOf(entry, version: 3),
            throwsA(isA<NotFoundException>()),
          );
        });

        test('is not asked about again for a while, unless somebody wants '
            'the latest', () async {
          other.release(1);
          await find(nihongo);
          other.release(2);
          expect((await find(nihongo, fresh: false)).version, 1);
          final now = DateTime.now();
          await withClock(
            Clock.fixed(now.add(const Duration(minutes: 2))),
            () async {
              expect((await find(nihongo, fresh: false)).version, 1);
              expect((await find(nihongo)).version, 2);
            },
          );
          other.release(3);
          await withClock(
            Clock.fixed(now.add(const Duration(hours: 7))),
            () async => expect((await find(nihongo, fresh: false)).version, 3),
          );
        });

        test('stands as last read while its instance does not answer, and is '
            'gone once it gives it out no longer', () async {
          other.release(1);
          final entry = await find(nihongo);
          final before = await contentOf(entry);
          final now = DateTime.now();
          network.hosts.remove('other.example');
          await withClock(
            Clock.fixed(now.add(const Duration(days: 1))),
            () async {
              expect((await find(nihongo)).version, 1);
              expect(await contentOf(entry), before);
            },
          );
          network.hosts['other.example'] = other.answer;
          other.instead[''] = HttpAnswer(404);
          await withClock(
            Clock.fixed(now.add(const Duration(days: 2))),
            () async {
              await expectLater(
                find(nihongo),
                refused(ElsewhereRefusal.notFound),
              );
              await expectLater(
                contentOf(entry),
                throwsA(isA<NotFoundException>()),
              );
            },
          );
          expect(
            Directory(
              '${repositoriesFolder.path}/elsewhere/${entry.publicId.uuid}',
            ).existsSync(),
            isFalse,
          );
          // Back again, it is the one it was.
          other.instead.clear();
          await withClock(
            Clock.fixed(now.add(const Duration(days: 3))),
            () async {
              expect((await find(nihongo)).publicId, entry.publicId);
              expect(await contentOf(entry), before);
            },
          );
        });

        test('keeps its files while they are needed, and its hash for '
            'good', () async {
          final image = utf8.encode('an image');
          other.release(1, files: [image]);
          final entry = await find(nihongo);
          await contentOf(entry);
          await fileOf(entry, image);
          final now = DateTime.now();
          Future<int> pruneAfter(int days) =>
              pruneElsewhere(session, now: now.add(Duration(days: days)));
          expect(await pruneAfter(89), 0);
          await withClock(
            Clock.fixed(now.add(const Duration(days: 80))),
            () => contentOf(entry),
          );
          expect(await pruneAfter(100), 0);
          expect(await pruneAfter(171), 1);
          expect(
            Directory('${repositoriesFolder.path}/elsewhere').listSync(),
            isEmpty,
          );
          // Its own instance gives something else for it now.
          other.release(1, cards: {'a': 'something else'}, files: [image]);
          await expectLater(
            contentOf(entry),
            refused(ElsewhereRefusal.changed),
          );
        });

        test('takes up no more disk than it may: what nobody needed the '
            'longest goes, and is fetched again', () async {
          StudysetSources.use(
            pod,
            const StudysetSources([
              StudysetSources.direct,
            ], maxKeptBytes: 100000),
          );
          List<int> image(int number) => List.filled(40000, number);
          final now = DateTime.now();
          late ExploreEntry entry;
          for (final version in [1, 2, 3]) {
            other.release(
              version,
              files: [
                image(version),
                if (version != 2) utf8.encode('in the first and the third'),
              ],
            );
            await withClock(
              Clock.fixed(now.add(Duration(hours: 2 * version))),
              () async {
                entry = await find(nihongo);
                await contentOf(entry);
                await fileOf(entry, image(version));
                if (version == 1) {
                  await fileOf(
                    entry,
                    utf8.encode('in the first and the third'),
                  );
                }
              },
            );
          }
          final folder =
              Directory('${repositoriesFolder.path}/elsewhere')
                      .listSync()
                      .single
                  as Directory;
          Set<String> namesIn(String path) => {
            for (final each in Directory('${folder.path}$path').listSync())
              each.uri.pathSegments.lastWhere((part) => part.isNotEmpty),
          };
          expect(namesIn(''), {'2', '3', 'files'});
          expect(namesIn('/files'), {
            '${sha256.convert(image(2))}',
            '${sha256.convert(image(3))}',
            '${sha256.convert(utf8.encode('in the first and the third'))}',
          });

          other.asked.clear();
          expect(
            Uint8List.sublistView(
              await endpoints.explore.file(
                signedIn(ada),
                entry.publicId,
                1,
                '${sha256.convert(image(1))}',
              ),
            ),
            image(1),
          );
          expect(other.asked, ['/1', '/1/files/${sha256.convert(image(1))}']);

          // An operator allowed less since.
          StudysetSources.use(
            pod,
            const StudysetSources([StudysetSources.direct], maxKeptBytes: 1),
          );
          expect(await pruneElsewhere(session, now: now), greaterThan(0));
          expect(folder.parent.listSync(), isEmpty);
        });

        test('brings a file an earlier release had without asking', () async {
          final image = utf8.encode('an image');
          other.release(1, files: [image]);
          await fileOf(await find(nihongo), image);
          other
            ..release(2, files: [image])
            ..asked.clear();
          final entry = await withClock(
            Clock.fixed(DateTime.now().add(const Duration(minutes: 2))),
            () => find(nihongo),
          );
          expect(entry.version, 2);
          expect(await fileOf(entry, image), image);
          expect(other.asked, ['', '/2']);
        });

        test('found by the name of one inside it, is had whole', () async {
          other.release(1);
          expect(
            (await find('other.example/s/bunpou-cd45')).location,
            'other.example/s/nihongo-ab23',
          );
        });

        test('copied and published here, stays within its licence', () async {
          other
            ..release(1, license: 'CC-BY-SA-4.0')
            ..release(2, license: 'CC-BY-ND-4.0');
          final entry = await find(nihongo);
          Future<void> publish(String license) async {
            final copy = await asPerson(
              session,
              ada,
              (transaction) async => (await Studyset.db.insertRow(
                session,
                Studyset(
                  position: 'a0',
                  payload: _json({
                    'schemaVersion': 5,
                    'title': 'Mine',
                    'license': license,
                    'published': {
                      'publication': entry.publicId.uuid,
                      'item': const Uuid().v7(),
                      'version': 1,
                      'location': entry.location,
                    },
                  }),
                ),
                transaction: transaction,
              )).id!,
            );
            await endpoints.publish.publish(
              signedIn(ada),
              copy,
              'mine',
              '',
            );
          }

          await expectLater(
            publish('CC-BY-ND-4.0'),
            throwsA(
              isA<PublishRefusedException>().having(
                (error) => error.reason,
                'reason',
                PublishRefusal.forkForbidden,
              ),
            ),
          );
          other
            ..releases.clear()
            ..release(3, license: 'CC-BY-SA-4.0');
          await withClock(
            Clock.fixed(DateTime.now().add(const Duration(minutes: 2))),
            () => find(nihongo),
          );
          await expectLater(
            publish('CC-BY-4.0'),
            throwsA(
              isA<PublishRefusedException>().having(
                (error) => error.reason,
                'reason',
                PublishRefusal.licenseMustStay,
              ),
            ),
          );
        });
      });

      group('The sources', () {
        test('are asked in turn, the next where one has nothing or does not '
            'answer', () async {
          other.release(1);
          StudysetSources.use(
            pod,
            StudysetSources.from('gone.example,empty.example,direct'),
          );
          network.hosts['empty.example'] = (_) async => HttpAnswer(404);
          expect((await find(nihongo)).version, 1);
          expect(
            [for (final request in network.sent.take(3)) request.uri.host],
            ['gone.example', 'empty.example', 'other.example'],
          );
        });

        test('spare the instance itself where one has it, for the same '
            'content', () async {
          other.release(1);
          StudysetSources.use(
            pod,
            StudysetSources.from('keeps.example,direct'),
          );
          network.hosts['keeps.example'] = other.answer;
          network.hosts.remove('other.example');
          final entry = await find(nihongo);
          expect(await contentOf(entry), other.releases[1]!.json);
          expect(
            {for (final request in network.sent) request.uri.host},
            {'keeps.example'},
          );
        });

        test('are not asked past one that keeps it from this '
            'instance', () async {
          other.release(1);
          StudysetSources.use(
            pod,
            StudysetSources.from('keeps.example,direct'),
          );
          network.hosts['keeps.example'] = (_) async => HttpAnswer(403);
          await expectLater(find(nihongo), refused(ElsewhereRefusal.notFound));
          expect(other.asked, isEmpty);
        });

        test('off, nothing is asked', () async {
          other.release(1);
          StudysetSources.use(pod, StudysetSources.from('off'));
          await expectLater(
            find(nihongo),
            refused(ElsewhereRefusal.notOffered),
          );
          expect(network.sent, isEmpty);
        });
      });

      group('Refused', () {
        test('without signing in', () async {
          other.release(1);
          await expectLater(
            endpoints.explore.find(sessionBuilder, nihongo, fresh: true),
            throwsA(isA<ServerpodUnauthenticatedException>()),
          );
          expect(network.sent, isEmpty);
        });

        test('what is no address, or leads into the instance itself', () async {
          for (final address in [
            'nihongo',
            'http://other.example/s/nihongo-ab23',
            'localhost/s/nihongo-ab23',
            '127.0.0.1/s/nihongo-ab23',
            'halkyon.example/s/nothing-2345',
          ]) {
            await expectLater(
              find(address),
              refused(ElsewhereRefusal.notFound),
              reason: address,
            );
          }
          expect(network.sent, isEmpty);
        });

        test('a server an operator blocked, whoever would give it', () async {
          other.release(1);
          network.hosts['keeps.example'] = other.answer;
          StudysetSources.use(
            pod,
            StudysetSources.from('keeps.example,direct'),
          );
          await FederationBlockedDomain.db.insertRow(
            session,
            FederationBlockedDomain(
              domain: 'other.example',
              createdAt: DateTime.now(),
            ),
          );
          await expectLater(find(nihongo), refused(ElsewhereRefusal.notFound));
          expect(network.sent, isEmpty);
        });

        test('a version that holds something else than it did', () async {
          other.release(1);
          await find(nihongo);
          await Directory(
            '${repositoriesFolder.path}/elsewhere',
          ).delete(recursive: true);
          other.release(1, cards: {'a': 'another'});
          await expectLater(
            find(nihongo),
            refused(ElsewhereRefusal.changed),
          );
        });

        test('content that is not what the release names', () async {
          final image = utf8.encode('an image');
          other.release(1, files: [image]);
          final entry = await find(nihongo);
          other
            ..instead['/1/bundles/0'] = HttpAnswer(
              200,
              body: utf8.encode(
                bundleOf({
                  ...other.releases[1]!.json,
                  'cards/a.json': '{"id": "a", "payload": {"back": "bad"}}',
                }),
              ),
            )
            ..instead['/1/files/${sha256.convert(image)}'] = HttpAnswer(
              200,
              body: utf8.encode('no image'),
            );
          await expectLater(
            contentOf(entry),
            refused(ElsewhereRefusal.changed),
          );
          await expectLater(
            fileOf(entry, image),
            refused(ElsewhereRefusal.changed),
          );
          // Nothing of it was kept: put right, it is had.
          other.instead.clear();
          expect(await contentOf(entry), other.releases[1]!.json);
          expect(await fileOf(entry, image), image);
        });

        test('another release than the one asked for', () async {
          other
            ..release(1)
            ..release(2);
          other.instead['/2'] = _Other.json(other.document(1).toJson());
          await expectLater(find(nihongo), refused(ElsewhereRefusal.notTaken));
          other.instead['/2'] = _Other.json(
            other
                .document(
                  2,
                  at: const StudysetAddress('halkyon.li', 'nihongo-ab23'),
                )
                .toJson(),
          );
          await expectLater(find(nihongo), refused(ElsewhereRefusal.notTaken));
        });

        test('one whose licence does not let it be passed on, or hides '
            'that', () async {
          other.release(1, license: 'All rights reserved');
          await expectLater(find(nihongo), refused(ElsewhereRefusal.notTaken));
          // Says CC-BY of itself, and holds one that isn't.
          other.release(2, inner: 'All rights reserved');
          final entry = await withClock(
            Clock.fixed(DateTime.now().add(const Duration(minutes: 2))),
            () => find(nihongo),
          );
          await expectLater(
            contentOf(entry),
            refused(ElsewhereRefusal.notTaken),
          );
        });

        test('one with a file larger than this instance takes', () async {
          other.release(1);
          final document = other.document(1);
          other.instead['/1'] = _Other.json(
            ReleaseDocument.of(document.about, [
              ...document.content,
              (
                path: 'files/${'a' * 64}',
                size: 600 * 1024 * 1024,
                sha256: 'a' * 64,
              ),
            ]).toJson(),
          );
          await expectLater(find(nihongo), refused(ElsewhereRefusal.notTaken));
        });

        test('one saying it is by somebody of another instance, or by a name '
            'that misleads', () async {
          other.release(1);
          for (final author in [
            (address: 'ada@halkyon.example', name: 'Ada'),
            (address: 'emi', name: 'Emi'),
            (address: 'emi@other.example.evil.example', name: 'Emi'),
            (address: 'emi@other.example', name: 'Emi\u202e'),
            (address: 'emi@other.example', name: 'Emi' * 100),
          ]) {
            other.instead[''] = _Other.json(
              ReleaseListing(
                address: _Other.address,
                author: author,
                releases: [
                  ListedRelease(
                    version: 1,
                    releasedAt: DateTime.utc(2026),
                    license: 'CC-BY-4.0',
                    counts: other.document(1).about.counts,
                  ),
                ],
              ).toJson(),
            );
            await expectLater(
              find(nihongo),
              refused(ElsewhereRefusal.notTaken),
              reason: '$author',
            );
          }
        });

        test('what cannot be read, and an address leading elsewhere', () async {
          other.release(1);
          for (final body in ['', '<html>', '[]', '{"format": 2}', '{}']) {
            other.instead[''] = HttpAnswer(200, body: utf8.encode(body));
            await expectLater(
              find(nihongo),
              refused(ElsewhereRefusal.notTaken),
              reason: body,
            );
          }
          other.instead[''] = _Other.json(
            const ReleaseListing(
              address: _Other.address,
              within: StudysetAddress('third.example', 'x-2345'),
            ).toJson(),
          );
          await expectLater(find(nihongo), refused(ElsewhereRefusal.notTaken));
          other.instead[''] = HttpAnswer(
            302,
            headers: {'location': 'https://third.example/'},
          );
          await expectLater(find(nihongo), refused(ElsewhereRefusal.notFound));
        });

        test('where nobody answers', () async {
          network.hosts.clear();
          await expectLater(
            find(nihongo),
            refused(ElsewhereRefusal.notReached),
          );
        });

        test('who asks for more than anybody needs', () async {
          final eve = (await AuthServices.instance.authUsers.create(
            session,
            scopes: {identified},
          )).id;
          people.add(eve);
          for (var i = 0; i < 120; i++) {
            await expectLater(
              find('other.example/s/none-$i', by: eve),
              refused(ElsewhereRefusal.notFound),
            );
          }
          await expectLater(
            find('other.example/s/none-x', by: eve),
            refused(ElsewhereRefusal.tooOften),
          );
        });
      });
    },
    databaseInterceptor: syncDatabaseInterceptor,
    rollbackDatabase: RollbackDatabase.disabled,
  );
}
