import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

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
import 'package:halkyone_halkyon_server/src/federation/federation_config.dart';
import 'package:halkyone_halkyon_server/src/federation/federation_operator_endpoint.dart';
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

/// Somebody on another server, `@bob@mastodon.example`.
final class _Bob extends LocalActors<String> {
  @override
  Future<LocalActor?> byIdentifier(String context, String identifier) async =>
      const {'bob', 'cem'}.contains(identifier)
      ? LocalActor(identifier: identifier, username: identifier)
      : null;

  @override
  Future<String?> identifierOf(String context, String username) async =>
      const {'bob', 'cem'}.contains(username) ? username : null;
}

ByteData _json(Map<String, Object?> json) =>
    ByteData.sublistView(utf8.encode(jsonEncode(json)));

void main() {
  withServerpod(
    'Federation',
    (sessionBuilder, endpoints) {
      late Session session;
      late Serverpod pod;
      late TestNetwork network;
      late FederationServer<FederationContext> halkyon;
      late FederationServer<String> mastodon;
      late MemoryFederationStore<String> mastodons;
      late List<ReceivedActivity> heard;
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
        addStudysetPageRoute(pod);
        halkyon = HalkyoneFederation.of(pod);
        Future<HttpAnswer> answer(HttpMessage request) async =>
            await halkyon.handle(
              sessionBuilder.build().federation(),
              request,
            ) ??
            HttpAnswer(404);
        network.hosts['halkyon.example'] = answer;
        // The account domain, which leads WebFinger to the instance's own.
        network.hosts[halkyon.accountDomain] = answer;
      });

      setUp(() async {
        Serverpod.instance.initializeOfflineSync(syncTables: syncTables);
        useHalkyonBase(sessionBuilder);
        useFederation(pod, federates: true);
        session = sessionBuilder.build();
        repositoriesFolder = await Directory.systemTemp.createTemp('repos-');
        heard = [];
        mastodon = FederationServer<String>(
          origin: Uri.parse('https://mastodon.example'),
          store: mastodons = MemoryFederationStore(),
          actors: _Bob(),
          transport: network,
          software: Software(name: 'mastodon', version: '4.5'),
          listeners: {
            for (final type in ['Create', 'Announce', 'Update', 'Delete'])
              type: (_, activity) async => heard.add(activity),
          },
        );
        network.add(mastodon, () => '');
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

      Future<UuidValue> newPerson(String handle) async {
        final person = (await AuthServices.instance.authUsers.create(
          session,
          scopes: {identified},
        )).id;
        people.add(person);
        await saveProfile(session, person, handle: handle, displayName: handle);
        return person;
      }

      Future<UuidValue> studyset(
        String title, {
        UuidValue? inside,
        String? description,
      }) => asPerson(
        session,
        ada,
        (transaction) async => (await Studyset.db.insertRow(
          session,
          Studyset(
            parentId: inside,
            position: 'a0',
            payload: _json({
              'schemaVersion': 4,
              'title': title,
              if (inside == null) 'license': 'CC-BY-4.0',
              if (description != null)
                'description': {
                  'formatVersion': 1,
                  'editor': {
                    'document': {
                      'type': 'page',
                      'children': [
                        {
                          'type': 'paragraph',
                          'data': {
                            'delta': [
                              {'insert': description},
                            ],
                          },
                        },
                      ],
                    },
                  },
                },
            }),
          ),
          transaction: transaction,
        )).id!,
      );

      Future<void> card(UuidValue studyset) => asPerson(session, ada, (
        transaction,
      ) async {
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
            payload: _json({
              'schemaVersion': 8,
              'type': 'vocabulary',
              'front': 'つもり',
              'back': 'intention',
            }),
          ),
          transaction: transaction,
        );
      });

      Future<Publication> publish(
        UuidValue studyset, {
        String notes = '',
        String slug = 'japanese',
      }) => endpoints.publish.publish(signedIn(ada), studyset, slug, notes);

      Future<FederationChoice> choose({required bool isOn}) =>
          endpoints.federation.choose(signedIn(ada), isOn);

      /// Delivers on both servers until nothing is due.
      Future<void> settle() async {
        while (await halkyon.deliverDue(
                  (action) => pod.withSession(
                    (session) => action(session.federation()),
                  ),
                ) +
                await mastodon.deliverDue((action) => action('')) >
            0) {}
      }

      Future<Map<String, PublishedPart>> parts() async => {
        for (final part in await PublishedPart.db.find(session))
          part.title: part,
      };

      Uri actorOf(PublishedPart part) =>
          halkyon.addresses.actor(part.actorId.uuid);

      /// What anyone gets of [uri] over ActivityPub.
      Future<HttpAnswer> read(Uri uri) => network.send(
        HttpMessage(
          method: 'GET',
          uri: uri,
          headers: {'accept': 'application/activity+json'},
        ),
      );

      Map<String, Object?> jsonOf(HttpAnswer answer) =>
          jsonDecode(utf8.decode(answer.body)) as Map<String, Object?>;

      /// Whom a search on Mastodon finds; null for nobody.
      Future<RemoteActor?> find(String name) async {
        try {
          return await mastodon.findActor(
            '',
            '$name@${halkyon.accountDomain}',
          );
        } on FetchException {
          return null;
        }
      }

      TestSessionBuilder operator() => sessionBuilder.copyWith(
        authentication: AuthenticationOverride.authenticationInfo(
          const Uuid().v4(),
          {identified, instanceOperator},
        ),
      );

      /// Whether [who] on Mastodon follows [actor], having asked anew.
      Future<bool> mayFollow(Uri actor, {String who = 'bob'}) async {
        await mastodon.follow('', who, actor);
        await settle();
        return (await mastodon.following('', who, actor))?.isAccepted ?? false;
      }

      var reports = 0;

      /// Has Mastodon report [objects], signed by bob there.
      Future<int> report(List<Uri> objects, {String text = ''}) async {
        final keys = (await mastodons.identity('', 'bob'))!.keys!;
        final answer = await network.send(
          signRequest(
            HttpMessage(
              method: 'POST',
              uri: halkyon.addresses.sharedInbox,
              headers: const {'content-type': activityJson},
              body: utf8.encode(
                jsonEncode({
                  'id': 'https://mastodon.example/reports/${reports++}',
                  'type': 'Flag',
                  'actor': '${mastodon.addresses.actor('bob')}',
                  'object': [for (final object in objects) '$object'],
                  'content': text,
                }),
              ),
            ),
            style: HttpSignatureStyle.cavage,
            now: DateTime.now(),
            keyId: mastodon.addresses.rsaKey('bob'),
            key: RsaKeyPair.fromPem(keys.rsaPem),
          ),
        );
        return answer.status;
      }

      Future<List<FederationReportView>> waiting() =>
          endpoints.federationOperator.reports(operator(), offset: 0);

      Future<void> bobFollows(Uri actor) async {
        await mastodon.follow('', 'bob', actor);
        await settle();
        expect(
          (await mastodon.following('', 'bob', actor))?.isAccepted,
          isTrue,
        );
      }

      /// Japanese with Grammar in it, and Katakana in that, a flashcard in
      /// each.
      Future<({UuidValue root, UuidValue grammar, UuidValue katakana})>
      japanese() async {
        final root = await studyset('Japanese', description: 'N5 <to> N1');
        final grammar = await studyset('Grammar', inside: root);
        final katakana = await studyset('Katakana', inside: grammar);
        for (final each in [root, grammar, katakana]) {
          await card(each);
        }
        return (root: root, grammar: grammar, katakana: katakana);
      }

      test('nobody and nothing is found until the person switches it on, and '
          'then they and every studyset they published', () async {
        final studysets = await japanese();
        final before = await publish(studysets.root);
        expect(before.pageUrl, isNull);
        expect(before.followAt, isNull);
        final all = await parts();
        Future<List<Object?>> found() async => [
          (await find('@ada'))?.id,
          for (final part in all.values) (await find('@${part.name}'))?.id,
        ];
        expect(await found(), everyElement(isNull));
        for (final part in all.values) {
          expect((await read(actorOf(part))).status, 404);
          expect((await studysetPage(session, part.name)).status, 404);
        }

        final choice = await choose(isOn: true);
        expect(choice.isOn, isTrue);
        expect(choice.address, '@ada@${halkyon.accountDomain}');
        expect(await found(), everyElement(isNotNull));
        expect(
          (await profileOf(session, ada))!.handleFixed,
          isTrue,
          reason: 'Others know them by it now.',
        );
        final after = await endpoints.publish.publication(
          signedIn(ada),
          studysets.root,
        );
        final name = all['Japanese']!.name;
        expect(after!.pageUrl, 'https://halkyon.example/s/$name');
        expect(after.followAt, '@$name@${halkyon.accountDomain}');
      });

      test(
        'what others are shown names nobody by the ids kept here, tells no '
        'numbers of followers, and has the tree for other instances',
        () async {
          final studysets = await japanese();
          await publish(studysets.root);
          await choose(isOn: true);
          final all = await parts();

          final person = await find('@ada');
          final shown = utf8.decode((await read(person!.id)).body);
          expect(shown, isNot(contains(ada.uuid)));
          final grammar = jsonOf(await read(actorOf(all['Grammar']!)));
          expect(jsonEncode(grammar), isNot(contains(studysets.grammar.uuid)));
          expect(grammar['type'], 'Group');
          expect(grammar['name'], 'Japanese › Grammar');
          expect(grammar['studysetIn'], '${actorOf(all['Japanese']!)}');
          expect(grammar['studysets'], ['${actorOf(all['Katakana']!)}']);
          final top = jsonOf(await read(actorOf(all['Japanese']!)));
          expect(top['summary'], contains('N5 &lt;to&gt; N1'));
          for (final actor in [shown, jsonEncode(grammar)]) {
            final followers = jsonOf(
              await read(
                Uri.parse(
                  (jsonDecode(actor) as Map)['followers'] as String,
                ),
              ),
            );
            expect(followers, isNot(contains('totalItems')));
          }
        },
      );

      test("a person's followers get the first release of each studyset, a "
          "studyset's every later one", () async {
        await choose(isOn: true);
        await bobFollows((await find('@ada'))!.id);
        final studysets = await japanese();
        final published = await publish(studysets.root, notes: 'Begun.');
        await settle();

        final first = heard.single;
        expect(first.type, 'Create');
        expect(first.senderId, (await find('@ada'))!.id);
        expect(first.object!.html('content'), contains('Japanese'));
        expect(first.object!.html('content'), contains('N5 &lt;to&gt; N1'));
        expect(first.object!.html('content'), contains('Begun.'));
        expect(first.object!.html('content'), contains(published.pageUrl));
        // Its address answers with the same.
        final read1 = jsonOf(await read(first.object!.id!));
        expect(read1['content'], first.object!.json['content']);

        heard.clear();
        await card(studysets.root);
        await publish(studysets.root, notes: 'More.');
        await settle();
        expect(heard, isEmpty, reason: 'Bob follows Ada, not Japanese.');

        final root = actorOf((await parts())['Japanese']!);
        await bobFollows(root);
        await card(studysets.root);
        await publish(studysets.root, notes: '<b>Even more</b>');
        await settle();
        final third = heard.singleWhere((each) => each.type == 'Create');
        expect(third.senderId, root);
        expect(third.object!.html('content'), contains('v3'));
        expect(
          third.object!.html('content'),
          contains('&lt;b&gt;Even more&lt;/b&gt;'),
        );
      });

      test('a studyset inside another passes on the releases that change it, '
          'and no others', () async {
        await choose(isOn: true);
        final studysets = await japanese();
        await publish(studysets.root);
        final all = await parts();
        await bobFollows(actorOf(all['Grammar']!));

        await card(studysets.root);
        await publish(studysets.root);
        await settle();
        expect(heard, isEmpty, reason: 'Nothing in Grammar changed.');

        await card(studysets.katakana);
        await publish(studysets.root);
        await settle();
        final boost = heard.singleWhere((each) => each.type == 'Announce');
        expect(boost.senderId, actorOf(all['Grammar']!));
        final note = jsonOf(await read(boost.objectId!));
        expect(note['attributedTo'], '${actorOf(all['Japanese']!)}');
        expect(
          note['tag'],
          contains(
            allOf(
              containsPair('type', 'Link'),
              containsPair('href', '${actorOf(all['Japanese']!)}'),
            ),
          ),
        );
      });

      test('switched off, nothing of theirs is shown or sent; on again, it is '
          'as before, with the same followers', () async {
        await choose(isOn: true);
        final studysets = await japanese();
        await publish(studysets.root);
        final all = await parts();
        final root = actorOf(all['Japanese']!);
        await bobFollows(root);
        final page = all['Japanese']!.name;
        expect((await studysetPage(session, page)).status, 200);

        expect((await choose(isOn: false)).isOn, isFalse);
        expect((await read(root)).status, 404);
        expect((await studysetPage(session, page)).status, 404);
        await card(studysets.root);
        final paused = await publish(studysets.root);
        expect(paused.pageUrl, isNull);
        await settle();
        expect(heard, isEmpty);
        final missed = await read(
          halkyon.addresses.object('releases/${paused.publicId.uuid}/2'),
        );
        expect(missed.status, 404);

        await choose(isOn: true);
        expect((await read(root)).status, 200);
        await card(studysets.root);
        await publish(studysets.root);
        await settle();
        expect(
          heard.where((each) => each.type == 'Create').single.senderId,
          root,
        );
      });

      test('a withdrawn studyset is gone from the web and other servers until '
          'it is back', () async {
        await choose(isOn: true);
        final studysets = await japanese();
        await publish(studysets.root);
        final all = await parts();
        final withdrawn = await endpoints.publish.withdraw(
          signedIn(ada),
          studysets.root,
        );
        expect(withdrawn.pageUrl, isNull);
        expect(withdrawn.followAt, isNull);
        for (final part in all.values) {
          expect((await studysetPage(session, part.name)).status, 404);
          expect((await read(actorOf(part))).status, 404);
        }
        await publish(studysets.root);
        expect(
          (await studysetPage(session, all['Grammar']!.name)).status,
          200,
        );
      });

      test('deleting the person tells the servers that know them or their '
          'studysets, for good', () async {
        await choose(isOn: true);
        final studysets = await japanese();
        await publish(studysets.root);
        final person = (await find('@ada'))!.id;
        final root = actorOf((await parts())['Japanese']!);
        await bobFollows(person);
        await bobFollows(root);

        await deletePerson(session, ada);
        people.remove(ada);
        expect(await FederatedPerson.db.count(session), 0);
        expect(await PublishedPart.db.count(session), 0);
        expect((await read(person)).status, 410);
        expect((await read(root)).status, 410);
        await settle();
        expect(await mastodon.following('', 'bob', person), isNull);
        expect(await mastodon.following('', 'bob', root), isNull);
      });

      test('those deleted while the instance did not federate are told of once '
          'it does', () async {
        await choose(isOn: true);
        final person = (await find('@ada'))!.id;
        await bobFollows(person);
        useFederation(pod, federates: false);
        await deletePerson(session, ada);
        people.remove(ada);

        useFederation(pod, federates: true);
        await forgetTheGone(pod);
        await settle();
        expect((await read(person)).status, 410);
        expect(await mastodon.following('', 'bob', person), isNull);
      });

      group('Followers', () {
        late Uri person;
        late Uri grammar;

        setUp(() async {
          await choose(isOn: true);
          await publish((await japanese()).root);
          person = (await find('@ada'))!.id;
          grammar = actorOf((await parts())['Grammar']!);
          await bobFollows(person);
          await bobFollows(grammar);
          expect(await mayFollow(grammar, who: 'cem'), isTrue);
        });

        Future<List<FediverseFollower>> followers({String? after}) =>
            endpoints.federation.followers(signedIn(ada), after: after);

        test('are listed for the person alone, once each, with what they '
            'follow', () async {
          final [bob, cem] = await followers();
          expect(bob.name, '@bob@mastodon.example');
          expect(bob.followsPerson, isTrue);
          expect(bob.studysets, ['Grammar']);
          expect(cem.followsPerson, isFalse);
          expect(cem.studysets, ['Grammar']);
          expect(
            (await followers(after: bob.remote)).map((each) => each.name),
            ['@cem@mastodon.example'],
          );

          final eve = await newPerson('eve');
          expect(
            await endpoints.federation.followers(signedIn(eve)),
            isEmpty,
          );
        });

        test('removed are told, and may ask again', () async {
          final [bob, _] = await followers();
          await endpoints.federation.removeFollower(signedIn(ada), bob.remote);
          await settle();
          expect(await mastodon.following('', 'bob', person), isNull);
          expect(await mastodon.following('', 'bob', grammar), isNull);
          expect((await followers()).single.name, '@cem@mastodon.example');
          expect(await mayFollow(person), isTrue);
        });

        test('blocked follow nothing of theirs, now or later, until '
            'unblocked', () async {
          final [bob, _] = await followers();
          await endpoints.federation.block(signedIn(ada), bob.remote);
          await endpoints.federation.block(signedIn(ada), bob.remote);
          await settle();
          expect(await mastodon.following('', 'bob', person), isNull);
          expect(await mayFollow(person), isFalse);
          expect(await mayFollow(grammar), isFalse);
          final later = await studyset('Chinese');
          await card(later);
          await publish(later, slug: 'chinese');
          expect(
            await mayFollow(actorOf((await parts())['Chinese']!)),
            isFalse,
          );
          expect((await followers()).single.name, '@cem@mastodon.example');
          expect(
            (await endpoints.federation.blocked(signedIn(ada))).single.name,
            '@bob@mastodon.example',
          );

          await endpoints.federation.unblock(signedIn(ada), bob.remote);
          expect(await endpoints.federation.blocked(signedIn(ada)), isEmpty);
          expect(await mayFollow(person), isTrue);
        });

        test("nobody else's are removed, blocked or unblocked", () async {
          final eve = await newPerson('eve');
          final [bob, cem] = await followers();
          await endpoints.federation.block(signedIn(ada), cem.remote);
          await endpoints.federation.removeFollower(signedIn(eve), bob.remote);
          await endpoints.federation.block(signedIn(eve), bob.remote);
          await endpoints.federation.unblock(signedIn(eve), cem.remote);
          await settle();
          expect((await followers()).single.name, bob.name);
          expect(await mayFollow(person), isTrue);
          expect(await mayFollow(person, who: 'cem'), isFalse);
          expect(
            (await endpoints.federation.blocked(signedIn(eve))).single.name,
            bob.name,
          );
        });

        test('nobody unknown is blocked', () async {
          for (final remote in ['bob', 'https://mastodon.example/nobody']) {
            await expectLater(
              endpoints.federation.block(signedIn(ada), remote),
              throwsA(isA<NotFoundException>()),
            );
          }
        });

        test('blocks and reports go with the person', () async {
          final [bob, _] = await followers();
          expect(await report([person]), 202);
          await endpoints.federation.block(signedIn(ada), bob.remote);
          await deletePerson(session, ada);
          expect(await FederationBlock.db.count(session), 0);
          expect(await FederationReport.db.count(session), 0);
        });
      });

      group('Operators', () {
        late Uri person;

        setUp(() async {
          await choose(isOn: true);
          await publish((await japanese()).root);
          person = (await find('@ada'))!.id;
          await bobFollows(person);
        });

        test('read what other servers report, and settle it', () async {
          final all = await parts();
          final root = await PublishedStudyset.db.findFirstRow(session);
          expect(
            await report(
              [
                person,
                actorOf(all['Grammar']!),
                halkyon.addresses.object(
                  'releases/${root!.publicId.uuid}/1',
                ),
                Uri.parse('https://elsewhere.example/notes/1'),
              ],
              text: ' <b>Spam</b> ',
            ),
            202,
          );
          final waits = (await waiting()).single;
          expect(waits.host, 'mastodon.example');
          expect(waits.text, '<b>Spam</b>');
          expect(waits.account, ada);
          expect(waits.handle, 'ada');
          expect(
            waits.about.map((each) => (each.title, each.version)),
            [('Grammar', null), ('Japanese', 1)],
          );
          expect(waits.about.first.pageUrl, startsWith('https://halkyon.'));
          final overview = await endpoints.federationOperator.overview(
            operator(),
          );
          expect(overview.federates, isTrue);
          expect(overview.reports, 1);

          await choose(isOn: false);
          expect((await waiting()).single.about.first.pageUrl, isNull);

          await endpoints.federationOperator.settle(operator(), id: waits.id);
          await endpoints.federationOperator.settle(operator(), id: waits.id);
          expect(await waiting(), isEmpty);
        });

        test('are not told of what is not here, nor more than so much by one '
            'server', () async {
          expect(
            await report([
              halkyon.addresses.actor(const Uuid().v4()),
              halkyon.addresses.actor('nobody'),
              halkyon.addresses.object('releases/${const Uuid().v4()}/1'),
              halkyon.addresses.object('releases/x/y'),
            ]),
            202,
          );
          expect(await waiting(), isEmpty);

          await FederationReport.db.insert(session, [
            for (var i = 0; i < 100; i++)
              FederationReport(
                receivedAt: DateTime.utc(2026),
                host: 'mastodon.example',
                text: '$i',
                authUserId: ada,
                studysets: const [],
                releases: const [],
              ),
          ]);
          expect(await report([person], text: 'One too many'), 202);
          expect(await FederationReport.db.count(session), 100);
          expect(await waiting(), hasLength(50));
          expect(
            (await endpoints.federationOperator.reports(
              operator(),
              offset: 50,
            )).first.text,
            '50',
          );
        });

        test('block a server: its followers and reports go, and it is heard '
            'no more, until unblocked', () async {
          await report([person]);
          expect(
            await endpoints.federationOperator.blockServer(
              operator(),
              ' https://Mastodon.example/@bob ',
            ),
            'mastodon.example',
          );
          expect(
            await endpoints.federationOperator.blockedServers(operator()),
            ['mastodon.example'],
          );
          expect(await waiting(), isEmpty);
          expect(await ActivityPubFollower.db.count(session), 0);
          expect(await report([person]), 403);

          await endpoints.federationOperator.unblockServer(
            operator(),
            'mastodon.example',
          );
          expect(await report([person]), 202);
          expect(await mayFollow(person), isTrue);
        });

        test('block neither this instance nor what is no server', () async {
          for (final name in [
            'halkyon.example',
            'example',
            '',
            'not a server',
            halkyon.accountDomain,
          ]) {
            expect(
              await endpoints.federationOperator.blockServer(operator(), name),
              isNull,
              reason: name,
            );
          }
          expect(
            await endpoints.federationOperator.blockedServers(operator()),
            isEmpty,
          );
        });

        test('suspending an account hide it and its studysets from other '
            'servers and the web, until it is approved again', () async {
          final all = await parts();
          final name = all['Grammar']!.name;
          // INSERT INTO "waiting_account" …, as `suspendAccount` does.
          await WaitingAccount.db.insertRow(
            session,
            WaitingAccount(
              authUserId: ada,
              since: DateTime.utc(2026),
              words: 'apple river stone cloud',
              suspendedAt: DateTime.utc(2026),
            ),
          );
          expect((await read(person)).status, 404);
          expect(await find('@ada'), isNull);
          expect(await find('@$name'), isNull);
          expect((await studysetPage(session, name)).status, 404);

          await WaitingAccount.db.deleteWhere(
            session,
            where: (t) => t.authUserId.equals(ada),
          );
          expect((await read(person)).status, 200);
          expect((await studysetPage(session, name)).status, 200);
        });

        test('a domain is understood as people write it', () {
          for (final text in [
            'mastodon.example',
            '@bob@mastodon.example',
            'https://mastodon.example:443/@bob',
            ' Mastodon.Example ',
            'mastodon.example/about',
          ]) {
            expect(domainOf(text), 'mastodon.example', reason: text);
          }
          for (final text in ['', 'bob', '127.0.0.1', 'a b.example', '.com']) {
            expect(domainOf(text), isNull, reason: text);
          }
        });
      });

      group('The page of a studyset', () {
        test('says what it is and what is in it, never a flashcard, in the '
            "visitor's language", () async {
          await choose(isOn: true);
          final studysets = await japanese();
          await publish(studysets.root);
          final all = await parts();
          final name = all['Grammar']!.name;

          final english = await studysetPage(session, name);
          expect(english.status, 200);
          expect(english.html, contains('<title>Japanese › Grammar</title>'));
          expect(
            english.html,
            contains('/s/${all['Japanese']!.name}">Japanese</a>'),
          );
          expect(
            english.html,
            contains('/s/${all['Katakana']!.name}">Katakana</a>'),
          );
          expect(english.html, contains('1 studyset inside · 2 flashcards'));
          expect(english.html, contains('CC-BY-4.0'));
          expect(english.html, contains('Ada L.'));
          expect(
            english.html,
            contains('@$name@${halkyon.accountDomain}'),
          );
          expect(english.html, isNot(contains('つもり')));
          expect(english.html, isNot(contains('intention')));

          final german = await studysetPage(
            session,
            name.toUpperCase(),
            acceptLanguage: 'de-DE,de;q=0.9',
          );
          expect(german.html, contains('1 Lernset darin · 2 Karteikarten'));

          final top = await studysetPage(session, all['Japanese']!.name);
          expect(top.html, contains('N5 &lt;to&gt; N1'));
          expect(top.html, isNot(contains('<to>')));
        });

        test('stays, and says so, once its tree no longer holds it', () async {
          await choose(isOn: true);
          final studysets = await japanese();
          await publish(studysets.root);
          final all = await parts();
          await asPerson(
            session,
            ada,
            (transaction) => Studyset.db.deleteWhere(
              session,
              where: (t) => t.id.equals(studysets.katakana),
              transaction: transaction,
            ),
          );
          await publish(studysets.root);

          final gone = await studysetPage(session, all['Katakana']!.name);
          expect(gone.status, 200);
          expect(
            gone.html,
            contains('This studyset is no longer part of it.'),
          );
          final grammar = await studysetPage(session, all['Grammar']!.name);
          expect(grammar.html, isNot(contains('Katakana')));
        });

        test('leads programs to its address for them', () async {
          await choose(isOn: true);
          final studysets = await japanese();
          await publish(studysets.root);
          final part = (await parts())['Grammar']!;
          final page = await studysetPage(
            session,
            part.name,
            accept: 'application/activity+json',
          );
          expect(page.status, 302);
          expect(page.location, '${actorOf(part)}');
        });

        test('is served over HTTP, as is what other servers ask', () async {
          await choose(isOn: true);
          final studysets = await japanese();
          await publish(studysets.root);
          final part = (await parts())['Grammar']!;
          await pod.webServer.start();
          final client = HttpClient();
          addTearDown(() => client.close(force: true));
          Future<(int, String)> get(String path) async {
            final request = await client.getUrl(
              Uri.parse('http://localhost:${pod.webServer.port}$path'),
            );
            final answer = await request.close();
            return (
              answer.statusCode,
              await answer.transform(utf8.decoder).join(),
            );
          }

          final (status, html) = await get('/s/${part.name}');
          expect(status, 200);
          expect(html, contains('Grammar'));
          expect((await get('/s/nothing-2345')).$1, 404);
          final (found, json) = await get(
            '/.well-known/webfinger?resource='
            'acct:${part.name}@${halkyon.accountDomain}',
          );
          expect(found, 200);
          expect(json, contains('${actorOf(part)}'));
        });
      });

      group('Refused', () {
        test('without signing in, or with an anonymous account', () async {
          for (final caller in [
            sessionBuilder,
            signedIn(ada, anonymous: true),
          ]) {
            await expectLater(
              endpoints.federation.choose(caller, true),
              throwsA(
                anyOf(
                  isA<ServerpodUnauthenticatedException>(),
                  isA<ServerpodInsufficientAccessException>(),
                ),
              ),
            );
            await expectLater(
              endpoints.federation.choice(caller),
              throwsA(
                anyOf(
                  isA<ServerpodUnauthenticatedException>(),
                  isA<ServerpodInsufficientAccessException>(),
                ),
              ),
            );
          }
          expect(await FederatedPerson.db.count(session), 0);
        });

        test('where the instance does not federate: nothing is switched on, '
            'shown or sent, and publishing goes as ever', () async {
          await choose(isOn: true);
          useFederation(pod, federates: false);
          expect(
            (await endpoints.federation.choice(signedIn(ada))).offered,
            isFalse,
          );
          final studysets = await japanese();
          final published = await publish(studysets.root);
          expect(published.pageUrl, isNull);
          expect(
            (await studysetPage(
              session,
              (await parts()).values.first.name,
            )).status,
            404,
          );
          expect((await choose(isOn: false)).isOn, isFalse);
          await expectLater(
            choose(isOn: true),
            throwsA(isA<NotFoundException>()),
          );
          expect(await ActivityPubActivity.db.count(session), 0);
        });

        test('who does not operate the instance: what is for operators, and '
            'without signing in what is for people', () async {
          final denied = throwsA(
            anyOf(
              isA<ServerpodUnauthenticatedException>(),
              isA<ServerpodInsufficientAccessException>(),
            ),
          );
          final operating = endpoints.federationOperator;
          for (final caller in [
            sessionBuilder,
            signedIn(ada, anonymous: true),
            signedIn(ada),
          ]) {
            await expectLater(operating.overview(caller), denied);
            await expectLater(operating.reports(caller, offset: 0), denied);
            await expectLater(operating.settle(caller, id: 1), denied);
            await expectLater(operating.blockedServers(caller), denied);
            await expectLater(
              operating.blockServer(caller, 'mastodon.example'),
              denied,
            );
            await expectLater(
              operating.unblockServer(caller, 'mastodon.example'),
              denied,
            );
          }
          const bob = 'https://mastodon.example/ap/actors/bob';
          for (final caller in [
            sessionBuilder,
            signedIn(ada, anonymous: true),
          ]) {
            await expectLater(endpoints.federation.followers(caller), denied);
            await expectLater(endpoints.federation.blocked(caller), denied);
            for (final call in [
              endpoints.federation.removeFollower,
              endpoints.federation.block,
              endpoints.federation.unblock,
            ]) {
              await expectLater(call(caller, bob), denied);
            }
          }
          expect(await FederationBlockedDomain.db.count(session), 0);
        });

        test('blocks where the instance does not federate', () async {
          useFederation(pod, federates: false);
          final gone = throwsA(isA<NotFoundException>());
          const bob = 'https://mastodon.example/ap/actors/bob';
          expect(await endpoints.federation.followers(signedIn(ada)), isEmpty);
          await expectLater(
            endpoints.federation.block(signedIn(ada), bob),
            gone,
          );
          await expectLater(
            endpoints.federation.removeFollower(signedIn(ada), bob),
            gone,
          );
          final overview = await endpoints.federationOperator.overview(
            operator(),
          );
          expect(overview.federates, isFalse);
          await expectLater(waiting(), gone);
          await expectLater(
            endpoints.federationOperator.blockServer(operator(), 'x.example'),
            gone,
          );
        });

        test('without a profile', () async {
          final bare = (await AuthServices.instance.authUsers.create(
            session,
            scopes: {identified},
          )).id;
          people.add(bare);
          await expectLater(
            endpoints.federation.choose(signedIn(bare), true),
            throwsA(isA<NotFoundException>()),
          );
        });
      });
    },
    databaseInterceptor: syncDatabaseInterceptor,
    rollbackDatabase: RollbackDatabase.disabled,
  );
}
