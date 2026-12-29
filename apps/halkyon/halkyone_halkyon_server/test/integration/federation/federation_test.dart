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
        FederationIdentity;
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

/// Somebody on another server, `@bob@mastodon.example`.
final class _Bob extends LocalActors<String> {
  @override
  Future<LocalActor?> byIdentifier(String context, String identifier) async =>
      identifier == 'bob'
      ? const LocalActor(identifier: 'bob', username: 'bob')
      : null;

  @override
  Future<String?> identifierOf(String context, String username) async =>
      username == 'bob' ? 'bob' : null;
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
          store: MemoryFederationStore(),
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
