import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_federation/testing.dart';
import 'package:halkyone_federation_server/federation.dart';
import 'package:halkyone_federation_server/halkyone_federation_server.dart'
    show
        ActivityPubActivity,
        ActivityPubDelivery,
        ActivityPubFollower,
        ActivityPubFollowing,
        ActivityPubReceived,
        ActivityPubRemoteActor,
        FederationBlockedDomain,
        FederationIdentity;
import 'package:halkyone_halkyon_distribution/halkyone_halkyon_distribution.dart';
import 'package:halkyone_halkyon_server/src/asset/asset_endpoint.dart';
import 'package:halkyone_halkyon_server/src/distribution/release_serving.dart';
import 'package:halkyone_halkyon_server/src/distribution/studyset_sources.dart';
import 'package:halkyone_halkyon_server/src/federation/federation_config.dart';
import 'package:halkyone_halkyon_server/src/federation/halkyon_federation.dart';
import 'package:halkyone_halkyon_server/src/feedback/feedback_elsewhere.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart' hide Note;
import 'package:halkyone_halkyon_server/src/publish/release_repository.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:serverpod_offline_sync_server/serverpod_offline_sync_server.dart';
import 'package:test/test.dart';

import '../support/auth_fixtures.dart';
import '../support/news_due.dart';
import '../support/sync_database.dart';
import '../test_tools/serverpod_test_tools.dart';

/// Who is on the other instance: `@emi`, who published `nihongo-ab23` there,
/// and `@mal`.
final class _Others extends LocalActors<String> {
  @override
  Future<LocalActor?> byIdentifier(String context, String identifier) async =>
      switch (identifier) {
        'emi' => LocalActor(
          identifier: identifier,
          username: identifier,
          name: 'Emi <b>\nX',
        ),
        'mal' => LocalActor(identifier: identifier, username: identifier),
        _ => null,
      };

  @override
  Future<String?> identifierOf(String context, String username) async =>
      await byIdentifier(context, username) == null ? null : username;

  @override
  Future<Map<String, Object?>?> object(String context, String id) async => null;
}

const _nihongo = StudysetAddress('other.example', 'nihongo-ab23');

final _image = Uint8List.fromList(utf8.encode('an image'));
final _hash = '${sha256.convert(_image)}';

/// A thread's payload, as the app writes it.
String _payload({
  String item = 'card-1',
  String body = 'Why',
  bool withFile = false,
}) => jsonEncode({
  'schemaVersion': 1,
  'target': {'kind': 'card', 'item': item, 'version': 1},
  'body': body,
  if (withFile) ...{
    'proposed': {'front': 'asset:x'},
    'files': [
      {'assetId': 'x', 'sha256': _hash, 'mimeType': 'image/png'},
    ],
  },
});

String _reply(String body) => jsonEncode({'schemaVersion': 1, 'body': body});

void main() {
  withServerpod(
    'Feedback between instances',
    (sessionBuilder, endpoints) {
      late Session session;
      late Serverpod pod;
      late TestNetwork network;
      late FederationServer<FederationContext> halkyon;
      late FederationServer<String> other;

      /// The `Offer`s the other instance got.
      late List<ReceivedActivity> offers;
      late List<ReceivedActivity> deletions;

      /// The licence of `nihongo-ab23`, or null where it isn't there, and the
      /// files the other instance gives out for suggestions written there.
      late String? license;
      late Map<String, Uint8List> files;
      late UuidValue ada;
      late UuidValue cyd;

      final people = <UuidValue>{};

      HttpAnswer studysetAnswer(String path) {
        final release = ReleaseDocument.of(
          ReleaseAbout(
            address: _nihongo,
            version: 1,
            releasedAt: DateTime.utc(2026, 12),
            notes: '',
            title: 'Nihongo',
            license: license!,
            counts: (studysets: 1, cards: 0, notes: 0, paths: 0, pdfs: 0),
          ),
          [(path: 'studyset.json', size: 2, sha256: _hash)],
        );
        return HttpAnswer.json(switch (path) {
          '' => ReleaseListing(
            address: _nihongo,
            author: (address: 'emi@other.example', name: 'Emi'),
            releases: [
              ListedRelease(
                version: 1,
                releasedAt: DateTime.utc(2026, 12),
                license: license!,
                counts: release.about.counts,
              ),
            ],
          ).toJson(),
          _ => release.toJson(),
        }, contentType: 'application/json');
      }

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
        SourceClient.use(pod, network);
        halkyon = HalkyoneFederation.of(pod);
      });

      setUp(() async {
        Serverpod.instance.initializeOfflineSync(syncTables: syncTables);
        useHalkyonBase(sessionBuilder);
        useFederation(pod, federates: true);
        StudysetSources.use(pod, StudysetSources.from(null));
        session = sessionBuilder.build();
        repositoriesFolder = await Directory.systemTemp.createTemp('repos-');
        offers = [];
        deletions = [];
        license = 'CC-BY-4.0';
        files = {};
        other = FederationServer<String>(
          origin: Uri.parse('https://other.example'),
          store: MemoryFederationStore(),
          actors: _Others(),
          transport: network,
          software: Software(name: 'halkyon', version: 'unknown'),
          listeners: {
            'Offer': (_, activity) async => offers.add(activity),
            'Delete': (_, activity) async => deletions.add(activity),
          },
        );
        network
          ..hosts.clear()
          ..hosts['other.example'] = (request) async {
            const base = '/$releasesPath/';
            if (!request.uri.path.startsWith(base)) {
              return await other.handle('', request) ?? HttpAnswer(404);
            }
            final path = request.uri.path.substring(base.length);
            if (path.startsWith('$_nihongo') && license != null) {
              return studysetAnswer(path.substring('$_nihongo'.length));
            }
            return switch (files[path]) {
              final file? => HttpAnswer(200, body: file),
              null => HttpAnswer(404),
            };
          };
        Future<HttpAnswer> answer(HttpMessage request) async =>
            await halkyon.handle(
              sessionBuilder.build().federation(),
              request,
            ) ??
            HttpAnswer(404);
        network.hosts['halkyon.example'] = answer;
        network.hosts[halkyon.accountDomain] = answer;
        Future<UuidValue> person(String handle, String name) async {
          final person = (await AuthServices.instance.authUsers.create(
            session,
            scopes: {identified},
          )).id;
          people.add(person);
          await saveProfile(session, person, handle: handle, displayName: name);
          return person;
        }

        ada = await person('ada', 'Ada L.');
        cyd = await person('cyd', 'Cyd');
      });

      tearDown(() async {
        useFederation(pod, federates: true);
        for (final person in people) {
          await deletePerson(session, person);
        }
        people.clear();
        await session.db.unsafeExecute(
          'TRUNCATE ${<Table<Object?>>[
            ActivityPubActivity.t,
            ActivityPubDelivery.t,
            ActivityPubFollower.t,
            ActivityPubFollowing.t,
            ActivityPubReceived.t,
            ActivityPubRemoteActor.t,
            FederationBlockedDomain.t,
            FederationIdentity.t,
          ].map((table) => '"${table.tableName}"').join(', ')}',
        );
        await ElsewhereStudyset.db.deleteWhere(
          session,
          where: (t) => t.id.notEquals(null),
        );
        await repositoriesFolder.delete(recursive: true);
        repositoriesFolder = null;
      });

      TestSessionBuilder signedIn(
        UuidValue person, {
        bool anonymous = false,
      }) => sessionBuilder.copyWith(
        authentication: AuthenticationOverride.authenticationInfo(
          person.uuid,
          anonymous ? const {} : {identified},
        ),
      );

      Future<void> settle() async {
        while (await halkyon.deliverDue(
                  (action) => pod.withSession(
                    (session) => action(session.federation()),
                  ),
                ) +
                await other.deliverDue((action) => action('')) >
            0) {}
      }

      Future<void> visible(UuidValue person, {bool isOn = true}) =>
          endpoints.federation.choose(signedIn(person), isOn);

      Future<List<FeedbackView>> inboxOf(UuidValue person) =>
          endpoints.elsewhereFeedback.inbox(signedIn(person));

      Matcher refused(FeedbackRefusal reason) => throwsA(
        isA<FeedbackRefusedException>().having(
          (it) => it.reason,
          'reason',
          reason,
        ),
      );

      /// What an offered [object] says.
      Map<String, Object?> saidIn(Map<String, Object?> object) => jsonDecode(
        ((object['attachment']! as List).single as Map)['content'] as String,
      ) as Map<String, Object?>;

      /// Has [by] on the other instance offer Ada an object saying [said].
      Future<void> offer(
        Map<String, Object?> said, {
        required UuidValue to,
        required String type,
        String by = 'emi',
        String id = 'feedback/0190aaaa-0000-7000-8000-000000000001',
        String? context,
        String? inReplyTo,
      }) async {
        final actor = (await FederatedPerson.db.findFirstRow(
          session,
          where: (t) => t.authUserId.equals(to),
        ))!.actorId.uuid;
        await other.publish(
          '',
          sender: by,
          type: 'Offer',
          object: {
            'type': type,
            'id': '${other.addresses.object(id)}',
            'attributedTo': '${other.addresses.actor(by)}',
            'context': ?context,
            'inReplyTo': ?inReplyTo,
            'attachment': [
              {
                'type': 'Document',
                'mediaType': 'application/vnd.halkyon.feedback+json',
                'content': jsonEncode(said),
              },
            ],
          },
          audience: Audience.only({halkyon.addresses.actor(actor)}),
        );
        await settle();
      }

      group('Written here, on a studyset of another instance', () {
        late UuidValue nihongo;

        setUp(() async {
          await visible(ada);
          nihongo = (await endpoints.explore.find(
            signedIn(ada),
            '$_nihongo',
            fresh: true,
          )).publicId;
        });

        Future<UuidValue> write({
          String kind = 'report',
          String? payload,
          UuidValue? by,
        }) => endpoints.elsewhereFeedback.write(
          signedIn(by ?? ada),
          nihongo,
          kind,
          payload ?? _payload(),
        );

        /// What Emi's instance answers Ada's thread [id].
        Future<void> answer(
          UuidValue id,
          int said, {
          String status = 'open',
          bool hidden = false,
          List<(String, String)> replies = const [],
          String by = 'emi',
        }) => offer(
          {
            'said': said,
            'status': status,
            'hidden': hidden,
            'replies': [
              for (final (id, body) in replies)
                {
                  'id': id,
                  'payload': _reply(body),
                  'at': '2026-12-30T10:00:00.000Z',
                },
            ],
          },
          to: ada,
          type: 'Note',
          by: by,
          id: 'feedback/of-emi',
          inReplyTo: '${halkyon.addresses.object('feedback/${id.uuid}')}',
        );

        test('goes to its author alone, and stays with who wrote '
            'it', () async {
          await endpoints.elsewhereFeedback.check(signedIn(ada), nihongo);
          final id = await write();
          await settle();

          final offered = offers.single;
          expect(offered.activity.uris('to'), [other.addresses.actor('emi')]);
          expect(offered.object!.type, 'Ticket');
          expect(offered.object!.json['context'], '${_nihongo.page}');
          expect(saidIn(offered.object!.json), {
            'said': 0,
            'replies': <Object?>[],
            'kind': 'report',
            'payload': _payload(),
          });

          final thread = (await inboxOf(ada)).single;
          expect(thread.threadId, id);
          expect(thread.publicId, nihongo);
          expect(thread.studysetTitle, 'Nihongo');
          expect(thread.location, '$_nihongo');
          expect(thread.writer.handle, 'ada');
          expect((thread.mine, thread.forMe), (true, false));
          expect(thread.unseen, isFalse);
          expect(
            await endpoints.feedback.threadsElsewhere(signedIn(ada), nihongo),
            hasLength(1),
          );
          expect(
            await endpoints.feedback.threadsElsewhere(signedIn(cyd), nihongo),
            isEmpty,
          );
          expect(await inboxOf(cyd), isEmpty);
          // Nobody else gets it, whoever asks for it by its address.
          final read = await network.send(
            HttpMessage(
              method: 'GET',
              uri: offered.object!.id!,
              headers: {'accept': 'application/activity+json'},
            ),
          );
          expect(read.status, 404);
        });

        test('shows what its author answers and decides, as new until '
            'read', () async {
          for (final person in [ada, cyd]) {
            await signInNotified(session, sessionBuilder, endpoints, person);
          }
          final id = await write();
          await settle();
          expect(await newsDue(session), isEmpty);
          await answer(
            id,
            2,
            status: 'declined',
            replies: [('11111111-1111-7111-8111-111111111111', 'No, sorry.')],
          );

          expect(await newsDue(session), {ada});
          var thread = (await inboxOf(ada)).single;
          expect(thread.status, 'declined');
          expect(thread.messages.single.payload, _reply('No, sorry.'));
          expect(thread.messages.single.fromAuthor, isTrue);
          expect(thread.messages.single.by.handle, 'emi@other.example');
          expect(await endpoints.elsewhereFeedback.unseen(signedIn(ada)), 1);
          await endpoints.inbox.markSeen(signedIn(ada), id);
          expect(await endpoints.elsewhereFeedback.unseen(signedIn(ada)), 0);

          // Older news arriving later, and somebody else's, change nothing.
          await answer(id, 1, status: 'accepted');
          await answer(id, 9, status: 'accepted', by: 'mal');
          await answer(id, 9, status: 'nonsense');
          expect(await newsDue(session), isEmpty);
          thread = (await inboxOf(ada)).single;
          expect(thread.status, 'declined');
          expect(thread.unseen, isFalse);

          await endpoints.elsewhereFeedback.reply(
            signedIn(ada),
            id,
            _reply('Why not?'),
          );
          await settle();
          final said = saidIn(offers.last.object!.json);
          expect(said['said'], 1);
          expect(
            ((said['replies']! as List).single as Map)['payload'],
            _reply('Why not?'),
          );
          await answer(
            id,
            3,
            status: 'accepted',
            replies: [('11111111-1111-7111-8111-111111111111', 'Yes, fine.')],
          );
          thread = (await inboxOf(ada)).single;
          expect(thread.status, 'accepted');
          expect(
            [for (final each in thread.messages) each.payload],
            unorderedEquals([_reply('Why not?'), _reply('Yes, fine.')]),
          );
        });

        test('a file a suggestion brings is given out to who knows the '
            'suggestion, while it is open', () async {
          await session.storage.storeFile(
            storageId: assetStorage,
            path: assetPath(ada, _hash),
            byteData: ByteData.sublistView(_image),
          );
          final id = await write(
            kind: 'suggestion',
            payload: _payload(withFile: true),
          );
          await settle();
          Future<ReleaseAnswer> ask(String id, String hash) =>
              answerForRelease(sessionBuilder.build(), [
                suggestionsFolder,
                id,
                hash,
              ]);
          expect((await ask(id.uuid, _hash)).body, _image);
          expect((await ask(id.uuid, 'a' * 64)).status, 404);
          expect((await ask(const Uuid().v7(), _hash)).status, 404);
          expect((await ask('x', _hash)).status, 404);
          final plain = await write();
          expect((await ask(plain.uuid, _hash)).status, 404);

          await visible(ada, isOn: false);
          expect((await ask(id.uuid, _hash)).status, 404);
          await visible(ada);
          await answer(id, 1, status: 'accepted');
          expect((await ask(id.uuid, _hash)).status, 404);
        });

        test('is refused, saying why, before anything is sent', () async {
          await expectLater(
            write(by: cyd),
            refused(FeedbackRefusal.notVisible),
          );
          await expectLater(
            endpoints.elsewhereFeedback.check(signedIn(cyd), nihongo),
            refused(FeedbackRefusal.notVisible),
          );
          await expectLater(
            endpoints.elsewhereFeedback.check(
              signedIn(ada),
              const Uuid().v4obj(),
            ),
            refused(FeedbackRefusal.notFound),
          );
          await expectLater(
            write(payload: _payload(body: 'x' * maxFeedbackBytes)),
            refused(FeedbackRefusal.tooLong),
          );
          await expectLater(write(kind: 'other'), throwsArgumentError);
          await expectLater(write(payload: '{}'), throwsArgumentError);
          useFederation(pod, federates: false);
          await expectLater(write(), refused(FeedbackRefusal.notOffered));
          expect(await inboxOf(ada), isEmpty);
          useFederation(pod, federates: true);

          for (final call in [
            () => endpoints.elsewhereFeedback.check(
              signedIn(ada, anonymous: true),
              nihongo,
            ),
            () => endpoints.elsewhereFeedback.write(
              signedIn(ada, anonymous: true),
              nihongo,
              'report',
              _payload(),
            ),
            () => endpoints.elsewhereFeedback.inbox(
              signedIn(ada, anonymous: true),
            ),
          ]) {
            await expectLater(
              call(),
              throwsA(isA<ServerpodInsufficientAccessException>()),
            );
          }
          await expectLater(
            endpoints.elsewhereFeedback.inbox(sessionBuilder),
            throwsA(isA<ServerpodUnauthenticatedException>()),
          );
          await expectLater(
            endpoints.feedback.threadsElsewhere(sessionBuilder, nihongo),
            throwsA(isA<ServerpodUnauthenticatedException>()),
          );
          await settle();
          expect(offers, isEmpty);
          expect(await ElsewhereFeedback.db.count(session), 0);
        });

        test('no suggestion where the licence allows no changed version, nor '
            'anything where the author is not there', () async {
          license = 'CC-BY-ND-4.0';
          await ElsewhereStudyset.db.deleteWhere(
            session,
            where: (t) => t.id.notEquals(null),
          );
          await endpoints.explore.find(
            signedIn(ada),
            '$_nihongo',
            fresh: true,
          );
          await expectLater(
            write(kind: 'suggestion'),
            refused(FeedbackRefusal.notFound),
          );
          await write();

          network.hosts.remove('other.example');
          await ActivityPubRemoteActor.db.deleteWhere(
            session,
            where: (t) => t.id.notEquals(null),
          );
          await expectLater(write(), refused(FeedbackRefusal.notReached));
        });

        test("nobody writes in, or decides on, somebody else's", () async {
          await visible(cyd);
          final id = await write();
          Matcher none() => throwsA(isA<NotFoundException>());
          await expectLater(
            endpoints.elsewhereFeedback.reply(signedIn(cyd), id, _reply('x')),
            none(),
          );
          await expectLater(
            endpoints.elsewhereFeedback.decide(signedIn(cyd), id, 'closed'),
            none(),
          );
          // Nor does its writer decide.
          await expectLater(
            endpoints.elsewhereFeedback.decide(signedIn(ada), id, 'accepted'),
            none(),
          );
          await expectLater(
            endpoints.elsewhereFeedback.file(signedIn(ada), id, _hash),
            none(),
          );
        });

        test('has an end in an hour, and in a thread', () async {
          final id = await write();
          for (var i = 0; i < maxFeedbackReplies; i++) {
            await endpoints.elsewhereFeedback.reply(
              signedIn(ada),
              id,
              _reply('$i'),
            );
          }
          await expectLater(
            endpoints.elsewhereFeedback.reply(signedIn(ada), id, _reply('x')),
            refused(FeedbackRefusal.tooMany),
          );
          for (var i = maxFeedbackReplies + 2; i < 60; i++) {
            await write();
          }
          await expectLater(write(), refused(FeedbackRefusal.tooOften));
        });

        test('goes with its writer, and the author is told', () async {
          await write();
          await settle();
          await deletePerson(session, ada);
          people.remove(ada);
          expect(await ElsewhereFeedback.db.count(session), 0);
          await settle();
          expect(deletions.map((each) => each.objectId), [
            offers.single.senderId,
          ]);
        });
      });

      group('Written elsewhere, on a studyset published here', () {
        late UuidValue studyset;
        late UuidValue japanese;
        late String page;

        setUp(() async {
          await visible(ada);
          studyset = await asPerson(
            session,
            ada,
            (transaction) async => (await Studyset.db.insertRow(
              session,
              Studyset(
                position: 'a0',
                payload: ByteData.sublistView(
                  utf8.encode(
                    jsonEncode({
                      'schemaVersion': 4,
                      'title': 'Japanese',
                      'license': 'CC-BY-4.0',
                    }),
                  ),
                ),
              ),
              transaction: transaction,
            )).id!,
          );
          japanese = (await endpoints.publish.publish(
            signedIn(ada),
            studyset,
            'japanese',
            '',
          )).publicId;
          final name = (await PublishedPart.db.findFirstRow(
            session,
            where: (t) => t.studysetId.equals(studyset),
          ))!.name;
          page = 'https://halkyon.example/s/$name';
        });

        /// Has Emi write a thread on Ada's Japanese.
        Future<void> thread({
          int said = 0,
          String kind = 'suggestion',
          String? payload,
          String id = 'feedback/0190aaaa-0000-7000-8000-000000000001',
          String by = 'emi',
          List<Object?> replies = const [],
          String? context,
        }) => offer(
          {
            'said': said,
            'kind': kind,
            'payload': payload ?? _payload(withFile: true),
            'replies': replies,
          },
          to: ada,
          type: 'Ticket',
          by: by,
          id: id,
          context: context ?? page,
        );

        Future<List<FeedbackView>> seenBy(UuidValue person) =>
            endpoints.feedback.threadsElsewhere(signedIn(person), japanese);

        test('reaches its author as new, and everyone here who learns '
            'it', () async {
          await thread();
          final mine = (await inboxOf(ada)).single;
          expect((mine.mine, mine.forMe, mine.unseen), (false, true, true));
          expect(mine.kind, 'suggestion');
          expect(mine.payload, _payload(withFile: true));
          expect(mine.studysetTitle, 'Japanese');
          expect(mine.writer.handle, 'emi@other.example');
          final others = (await seenBy(cyd)).single;
          expect(
            (others.mine, others.forMe, others.unseen),
            (
              false,
              false,
              false,
            ),
          );
          expect(await inboxOf(cyd), isEmpty);
          // As any feedback is, without a profile too.
          expect(
            await endpoints.feedback.threadsElsewhere(
              signedIn(cyd, anonymous: true),
              japanese,
            ),
            hasLength(1),
          );

          // Again, it is the same one; what it says stands.
          await thread(said: 1, payload: _payload(body: 'Else'));
          expect((await inboxOf(ada)).single.payload, mine.payload);
        });

        test('its author replies, hides and decides, which goes to who '
            'wrote it', () async {
          await thread();
          final id = (await inboxOf(ada)).single.threadId;
          final as = signedIn(ada);
          await endpoints.elsewhereFeedback.reply(as, id, _reply('Thanks'));
          await endpoints.elsewhereFeedback.decide(as, id, 'hidden');
          expect(await seenBy(cyd), isEmpty);
          expect((await seenBy(ada)).single.hidden, isTrue);
          await endpoints.elsewhereFeedback.decide(as, id, 'shown');
          await endpoints.elsewhereFeedback.decide(as, id, 'accepted');
          await settle();
          expect(offers, hasLength(4));
          final last = offers.last;
          expect(last.object!.type, 'Note');
          expect(
            last.object!.uri('inReplyTo'),
            other.addresses.object(
              'feedback/0190aaaa-0000-7000-8000-000000000001',
            ),
          );
          final said = saidIn(last.object!.json);
          expect(said['said'], 4);
          expect(said['status'], 'accepted');
          expect(said['hidden'], isFalse);
          expect(said['replies'], hasLength(1));
          expect((await seenBy(cyd)).single.status, 'accepted');

          // The next release credits who suggested it.
          await asPerson(
            session,
            ada,
            (transaction) async {
              final card = await Card.db.insertRow(
                session,
                Card(studysetId: studyset, position: 'a0'),
                transaction: transaction,
              );
              await CardRevision.db.insertRow(
                session,
                CardRevision(
                  cardId: card.id!,
                  parents: [],
                  authorId: ada,
                  payload: ByteData.sublistView(
                    utf8.encode(
                      jsonEncode({'schemaVersion': 9, 'type': 'frontBack'}),
                    ),
                  ),
                ),
                transaction: transaction,
              );
            },
          );
          await endpoints.publish.publish(as, studyset, 'japanese', '');
          final log = await Process.run('git', [
            '--git-dir',
            repositoryOf(japanese).directory.path,
            'log',
            '-1',
            '--format=%B',
            'v2',
          ]);
          expect(
            '${log.stdout}'.split('\n'),
            contains(
              matches(
                r'^Co-authored-by: Emi  ?b  ?X <emi@other\.example>$',
              ),
            ),
          );
        });

        test("brings the files its writer's instance gives out, held to "
            'their hashes', () async {
          await thread();
          final id = (await inboxOf(ada)).single.threadId;
          final as = signedIn(ada);
          Matcher none() => throwsA(isA<NotFoundException>());
          await expectLater(
            endpoints.elsewhereFeedback.file(as, id, _hash),
            none(),
          );
          files['$suggestionsFolder/0190aaaa-0000-7000-8000-000000000001/$_hash'] =
              Uint8List(3);
          await expectLater(
            endpoints.elsewhereFeedback.file(as, id, _hash),
            none(),
          );
          files['$suggestionsFolder/0190aaaa-0000-7000-8000-000000000001/$_hash'] =
              _image;
          expect(
            Uint8List.sublistView(
              await endpoints.elsewhereFeedback.file(as, id, _hash),
            ),
            _image,
          );
          await expectLater(
            endpoints.elsewhereFeedback.file(as, id, 'a' * 64),
            none(),
          );
          await expectLater(
            endpoints.elsewhereFeedback.file(signedIn(cyd), id, _hash),
            none(),
          );
          await FederationBlockedDomain.db.insertRow(
            session,
            FederationBlockedDomain(
              domain: 'other.example',
              createdAt: DateTime.now().toUtc(),
            ),
          );
          await expectLater(
            endpoints.elsewhereFeedback.file(as, id, _hash),
            none(),
          );
          expect(await seenBy(cyd), isEmpty);
          expect(await inboxOf(ada), isEmpty);
        });

        test('nobody is heard whom its author blocked', () async {
          await thread();
          await thread(
            id: 'feedback/0190aaaa-0000-7000-8000-000000000002',
            by: 'mal',
          );
          await endpoints.inbox.block(signedIn(ada), 'emi@other.example');
          expect(
            (await inboxOf(ada)).single.writer.handle,
            'mal@other.example',
          );
          expect(await seenBy(cyd), hasLength(1));
          await thread(id: 'feedback/0190aaaa-0000-7000-8000-000000000003');
          expect(await ElsewhereFeedback.db.count(session), 2);
          // Somebody who never wrote to Cyd is nobody to them.
          await expectLater(
            endpoints.inbox.block(signedIn(cyd), 'emi@other.example'),
            throwsA(isA<NotFoundException>()),
          );
        });

        test('only what is a report or a suggestion on what everyone may see '
            'is taken', () async {
          await thread(kind: 'draft');
          await thread(payload: '{}');
          await thread(payload: _payload(body: 'x' * maxFeedbackBytes));
          await thread(replies: [1]);
          await thread(
            replies: [
              for (var i = 0; i <= maxFeedbackReplies; i++)
                {
                  'id': '11111111-1111-7111-8111-111111111111',
                  'payload': _reply('$i'),
                  'at': '2026-12-30T10:00:00Z',
                },
            ],
          );
          await thread(context: 'https://halkyon.example/s/none-ab23');
          await thread(context: '${_nihongo.page}');
          await visible(ada, isOn: false);
          await thread();
          expect(await ElsewhereFeedback.db.count(session), 0);
        });

        test("nobody writes in another's, there either", () async {
          await thread();
          await offer(
            {'said': 5, 'replies': <Object?>[]},
            to: ada,
            type: 'Ticket',
            by: 'mal',
            context: page,
          );
          final thread_ = (await ElsewhereFeedback.db.find(session)).single;
          expect(thread_.heard, 0);
          expect(thread_.name, '@emi@other.example');
        });

        test('there is an end to what one person writes', () async {
          for (var i = 0; i <= maxThreadsAnHour; i++) {
            await thread(id: 'feedback/$i');
          }
          expect(
            await ElsewhereFeedback.db.count(session),
            maxThreadsAnHour,
          );
          await thread(id: 'feedback/of-mal', by: 'mal');
          expect(
            await ElsewhereFeedback.db.count(session),
            maxThreadsAnHour + 1,
          );
        });

        test('goes with who wrote it, and with who published it', () async {
          await thread();
          await thread(
            id: 'feedback/0190aaaa-0000-7000-8000-000000000002',
            by: 'mal',
          );
          await other.deleteActor(
            '',
            'emi',
            actors: {
              for (final person in await FederatedPerson.db.find(session))
                halkyon.addresses.actor(person.actorId.uuid),
            },
          );
          await settle();
          expect(
            (await inboxOf(ada)).single.writer.handle,
            'mal@other.example',
          );
          await deletePerson(session, ada);
          people.remove(ada);
          expect(await ElsewhereFeedback.db.count(session), 0);
        });
      });
    },
    databaseInterceptor: syncDatabaseInterceptor,
    rollbackDatabase: RollbackDatabase.disabled,
  );
}
