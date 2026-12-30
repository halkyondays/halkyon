import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:clock/clock.dart';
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
import 'package:halkyone_halkyon_server/src/discussion/discussion_rules.dart';
import 'package:halkyone_halkyon_server/src/distribution/elsewhere.dart';
import 'package:halkyone_halkyon_server/src/federation/federation_config.dart';
import 'package:halkyone_halkyon_server/src/federation/federation_operator_endpoint.dart';
import 'package:halkyone_halkyon_server/src/federation/foreign_posts.dart';
import 'package:halkyone_halkyon_server/src/federation/halkyon_federation.dart';
import 'package:halkyone_halkyon_server/src/federation/question_page.dart';
import 'package:halkyone_halkyon_server/src/federation/studyset_page.dart';
import 'package:halkyone_halkyon_server/src/feed/feed_intake.dart';
import 'package:halkyone_halkyon_server/src/feed/feed_read.dart';
import 'package:halkyone_halkyon_server/src/feed/feed_reader.dart';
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

/// Who is on another server: `@bob@mastodon.example` and `@cem`, `@club`, a
/// community, and `@nihongo`, a studyset of another Halkyon with `@bunpou`
/// in it.
final class _Bob extends LocalActors<String> {
  /// What they posted, by what its address is made of.
  final Map<String, Map<String, Object?>> posts = {};

  /// Where `@bob` moved to.
  Uri? movedTo;

  static Uri _at(String identifier) =>
      Uri.parse('https://mastodon.example/ap/actors/$identifier');

  @override
  Future<LocalActor?> byIdentifier(String context, String identifier) async =>
      switch (identifier) {
        'bob' => LocalActor(
          identifier: identifier,
          username: identifier,
          movedTo: movedTo,
        ),
        'cem' => LocalActor(
          identifier: identifier,
          username: identifier,
          alsoKnownAs: {_at('bob')},
        ),
        'club' => LocalActor(
          identifier: identifier,
          username: identifier,
          type: ActorType.group,
          name: 'The club',
        ),
        'nihongo' || 'bunpou' => LocalActor(
          identifier: identifier,
          username: identifier,
          type: ActorType.group,
          name: identifier == 'bunpou' ? 'Nihongo › Bunpou' : 'Nihongo',
          more: {
            'studysets': [
              if (identifier == 'nihongo') ...[
                '${_at('bunpou')}',
                'https://elsewhere.example/ap/actors/x',
              ],
            ],
          },
        ),
        _ => null,
      };

  @override
  Future<String?> identifierOf(String context, String username) async =>
      await byIdentifier(context, username) == null ? null : username;

  @override
  Future<Map<String, Object?>?> object(String context, String id) async =>
      posts[id];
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
      late _Bob mastodonians;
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
          actors: mastodonians = _Bob(),
          transport: network,
          software: Software(name: 'mastodon', version: '4.5'),
          listeners: {
            for (final type in [
              'Create',
              'Announce',
              'Update',
              'Delete',
              'Undo',
            ])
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

      /// What the web server answers at [path], over HTTP.
      Future<(int, String)> get(String path) async {
        if (!pod.webServer.running) {
          await pod.webServer.start();
        }
        final client = HttpClient();
        try {
          final request = await client.getUrl(
            Uri.parse('http://localhost:${pod.webServer.port}$path'),
          );
          final answer = await request.close();
          return (
            answer.statusCode,
            await answer.transform(utf8.decoder).join(),
          );
        } finally {
          client.close(force: true);
        }
      }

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

      Map<String, Object?> rich(String text) => {
        'formatVersion': 1,
        'editor': {
          'document': {
            'type': 'page',
            'children': [
              {
                'type': 'paragraph',
                'data': {
                  'delta': [
                    {'insert': text},
                  ],
                },
              },
            ],
          },
        },
      };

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

      group('Discussions', () {
        late UuidValue bella;
        late Map<String, PublishedPart> all;
        late ({UuidValue root, UuidValue grammar, UuidValue katakana})
        studysets;

        /// Ada's Japanese, published, with Bella to ask about it; both visible
        /// unless told otherwise.
        Future<void> published({
          bool isAdaVisible = true,
          bool isBellaVisible = true,
        }) async {
          bella = await newPerson('bella');
          studysets = await japanese();
          await publish(studysets.root);
          all = await parts();
          await choose(isOn: isAdaVisible);
          await endpoints.federation.choose(signedIn(bella), isBellaVisible);
        }

        Future<UuidValue> publicId() async =>
            (await PublishedStudyset.db.find(session)).single.publicId;

        /// Bella asks about Grammar.
        Future<UuidValue> ask({
          String title = 'Why <は>?',
          String text = 'Not が & why?',
        }) async => await endpoints.discussion.ask(
          signedIn(bella),
          await publicId(),
          DiscussionTarget(
            kind: 'studyset',
            item: studysets.grammar.uuid,
            version: 1,
          ),
          title,
          jsonEncode(rich(text)),
        );

        Uri addressOf(UuidValue post) =>
            halkyon.addresses.object('discussions/${post.uuid}');

        /// Also while she isn't visible.
        Future<Uri> actorOfBella() async => halkyon.addresses.actor(
          (await FederatedPerson.db.findFirstRow(
            session,
            where: (t) => t.authUserId.equals(bella),
          ))!.actorId.uuid,
        );

        var written = 0;

        /// Bob writes [text] on Mastodon, answering [on] or putting it to
        /// [to]; its address.
        Future<Uri> write(
          String text, {
          Uri? on,
          Uri? to,
          String who = 'bob',
          String? title,
          Audience? audience,
        }) async {
          final id = 'notes-${written++}';
          final target = to ?? halkyon.addresses.actor(bella.uuid);
          await mastodon.posts.post(
            '',
            sender: who,
            note: Note(
              id: id,
              type: title == null ? NoteType.note : NoteType.page,
              title: title,
              group: title == null ? null : to,
              publishedAt: DateTime.now(),
              inReplyTo: on == null
                  ? null
                  : (object: on, author: await actorOfBella()),
              text: NoteText(
                html: text,
                mentions: [
                  if (to != null && title == null)
                    Mention(actor: target, name: '@x@halkyon.example'),
                ],
              ),
            ),
            audience: audience ?? const Audience.public(),
          );
          await settle();
          return mastodon.addresses.object(id);
        }

        Future<DiscussionView> readAs(UuidValue person, UuidValue question) =>
            endpoints.discussions.read(signedIn(person), question);

        /// The questions [person] finds about the published studyset.
        Future<List<DiscussionSummary>> listAs(UuidValue person) async =>
            await endpoints.discussions.list(
              signedIn(person),
              await publicId(),
            );

        test('a question reaches the followers of who asked, of the studyset '
            'asked about and of every one it is inside of', () async {
          await published();
          await bobFollows(actorOf(all['Grammar']!));
          await mayFollow(actorOf(all['Japanese']!), who: 'cem');
          final question = await ask();
          await settle();

          final announced = [
            for (final each in heard)
              if (each.type == 'Announce') each,
          ];
          expect(heard, hasLength(announced.length));
          for (final studyset in ['Grammar', 'Japanese']) {
            final [passedOn, boosted] = [
              for (final each in announced)
                if (each.senderId == actorOf(all[studyset]!)) each,
            ];
            final inner = passedOn.activity.objects('object').single;
            expect(inner.type, 'Create');
            expect(inner.uri('actor'), await actorOfBella());
            expect(boosted.objectId, addressOf(question));
          }
          expect(
            announced.map((each) => each.senderId),
            isNot(contains(actorOf(all['Katakana']!))),
          );

          final page = jsonOf(await read(addressOf(question)));
          expect(page['type'], 'Page');
          expect(page['name'], 'Why <は>?');
          expect(page['content'], '<p>Not が &amp; why?</p>');
          expect(page['audience'], '${actorOf(all['Grammar']!)}');
          expect(
            page['url'],
            'https://halkyon.example/s/${all['Grammar']!.name}/$question',
          );
          expect(jsonEncode(page), isNot(contains(bella.uuid)));

          heard.clear();
          await bobFollows(await actorOfBella());
          await ask(title: 'Another');
          await settle();
          expect(
            heard.where((each) => each.type == 'Create').single.senderId,
            await actorOfBella(),
          );
        });

        test('answers and comments are told of as replies, with what becomes '
            'of them', () async {
          await published();
          await bobFollows(actorOf(all['Japanese']!));
          final question = await ask();
          final answer = await endpoints.discussion.answer(
            signedIn(ada),
            question,
            jsonEncode(rich('Topic.')),
          );
          final comment = await endpoints.discussion.comment(
            signedIn(bella),
            answer,
            'Oh & thanks',
          );
          final first = jsonOf(await read(addressOf(answer)));
          expect(first['type'], 'Note');
          expect(first['inReplyTo'], '${addressOf(question)}');
          expect(first['attributedTo'], '${(await find('@ada'))!.id}');
          final second = jsonOf(await read(addressOf(comment)));
          expect(second['inReplyTo'], '${addressOf(answer)}');
          expect(second['content'], '<p>Oh &amp; thanks</p>');

          await settle();
          heard.clear();
          await endpoints.discussion.edit(
            signedIn(ada),
            answer,
            jsonEncode(rich('The topic.')),
          );
          await settle();
          // From who wrote it, for Mastodon, and passed on.
          expect(heard, hasLength(2));
          expect(
            heard.where((each) => each.type == 'Update').single.senderId,
            (await find('@ada'))!.id,
          );
          final edit = heard
              .singleWhere((each) => each.type == 'Announce')
              .activity
              .objects('object')
              .single;
          expect(edit.type, 'Update');
          expect(
            edit.objects('object').single.html('content'),
            '<p>The topic.</p>',
          );

          heard.clear();
          // Bella replied under it: it stays, emptied, for her here alone.
          await endpoints.discussion.delete(signedIn(ada), answer);
          await settle();
          expect(heard.map((each) => each.type), contains('Delete'));
          final deleted = heard
              .singleWhere((each) => each.type == 'Announce')
              .activity
              .objects('object')
              .single;
          expect(deleted.type, 'Delete');
          expect(deleted.uri('object'), addressOf(answer));
          expect((await read(addressOf(answer))).status, 404);
          expect((await read(addressOf(comment))).status, 404);
        });

        test(
          'deleting a question tells of what of theirs goes with it',
          () async {
            await published();
            await bobFollows(actorOf(all['Japanese']!));
            final question = await ask();
            final comment = await endpoints.discussion.comment(
              signedIn(bella),
              question,
              'And another thing',
            );
            await settle();
            heard.clear();
            await endpoints.discussion.delete(signedIn(bella), question);
            await settle();
            expect(
              [
                for (final each in heard)
                  if (each.type == 'Announce')
                    each.activity.objects('object').single.uri('object'),
              ],
              unorderedEquals([addressOf(question), addressOf(comment)]),
            );
            expect((await read(addressOf(question))).status, 404);
            expect(await FediversePost.db.count(session), 0);
          },
        );

        test('what is longer than a post has to be is taken in, but not passed '
            'on', () async {
          await published();
          await bobFollows(actorOf(all['Japanese']!));
          final question = await ask();
          await settle();
          heard.clear();
          await write(
            '<p>Short</p><!--${'x' * maxPassedOnLength}-->',
            on: addressOf(question),
          );
          expect(
            (await readAs(ada, question)).answers.single.body,
            contains('Short'),
          );
          expect(heard.where((each) => each.type == 'Announce'), isEmpty);
        });

        test('what is deleted or hidden is not to be read from the studysets '
            'that passed it on either', () async {
          await published();
          await bobFollows(actorOf(all['Japanese']!));
          final question = await ask(text: 'Something private');
          final answered = await write(
            '<p>Something else private</p>',
            on: addressOf(question),
          );
          final passedOn = [
            for (final each in heard)
              if (each.type == 'Announce') each.activity.id!,
          ];
          expect(passedOn, hasLength(greaterThan(2)));
          Future<void> expectNothingPrivate() async {
            for (final uri in [
              for (final part in all.values)
                Uri.parse('${actorOf(part)}/outbox?page=true'),
              ...passedOn,
            ]) {
              expect(
                utf8.decode((await read(uri)).body),
                isNot(contains('private')),
              );
            }
          }

          await expectNothingPrivate();
          await mastodon.posts.delete(
            '',
            sender: 'bob',
            id: answered.pathSegments.last,
            audience: const Audience.public(),
          );
          await endpoints.discussion.delete(signedIn(bella), question);
          await settle();
          await expectNothingPrivate();
        });

        test('what somebody published is not to be read while they are not '
            'visible', () async {
          await published();
          await bobFollows(await actorOfBella());
          await ask();
          await settle();
          final created = heard
              .firstWhere((each) => each.type == 'Create')
              .activity
              .id!;
          expect((await read(created)).status, 200);
          await endpoints.federation.choose(signedIn(bella), false);
          expect((await read(created)).status, 404);
        });

        test('replies from elsewhere are answers, and comments under those, '
            'by whom everyone can tell', () async {
          await published();
          await bobFollows(actorOf(all['Japanese']!));
          final question = await ask();
          final name = halkyon.addresses.actor('x');
          final answered = await write(
            '<p><span class="h-card"><a href="$name" class="u-url mention">'
            '@<span>bella</span></a></span> It marks the <b>topic</b>.</p>'
            '<script>evil()</script>',
            on: addressOf(question),
          );
          final commented = await write(
            '<p>Agreed</p>',
            on: answered,
            who: 'cem',
          );
          await write('<p>Same here</p>', on: commented);

          final view = await readAs(ada, question);
          final answer = view.answers.single;
          expect(answer.by!.handle, 'bob@mastodon.example');
          expect(answer.by!.avatarUrl, isNull);
          expect(answer.url, '$answered');
          expect(answer.fromAuthor, isFalse);
          expect(answer.mine, isFalse);
          expect(answer.body, contains('topic'));
          expect(answer.body, isNot(contains('evil')));
          expect(answer.body, isNot(contains('bella')));
          expect(
            [for (final each in view.comments) (each.body, each.parentId)],
            [('Agreed', answer.id), ('Same here', answer.id)],
          );
          final summary = (await listAs(ada)).single;
          expect(summary.answers, 1);
          expect(summary.newsAt, view.comments.last.createdAt);
          expect(
            (await endpoints.discussion.inbox(signedIn(bella))).single.unseen,
            isTrue,
          );
          // Whoever follows the studyset is passed them on.
          expect(
            heard.where(
              (each) => each.activity
                  .objects('object')
                  .any((inner) => inner.uri('object') == answered),
            ),
            hasLength(1),
          );
          // They are Bob's to serve, not this server's.
          expect((await read(addressOf(answer.id))).status, 404);

          heard.clear();
          final reply = await endpoints.discussion.comment(
            signedIn(ada),
            answer.id,
            'Well put',
          );
          await settle();
          final told = heard.firstWhere((each) => each.type == 'Create');
          expect(told.object!.id, addressOf(reply));
          expect(told.object!.uri('inReplyTo'), answered);
          expect(told.object!.mentions, [mastodon.addresses.actor('bob')]);
          await endpoints.discussion.accept(
            signedIn(bella),
            question,
            answer.id,
          );
          expect(
            (await readAs(bella, question)).acceptedAnswerId,
            answer.id,
          );
        });

        test('a question from elsewhere is put to a studyset by naming it, or '
            'posted in it', () async {
          await published();
          await mayFollow(actorOf(all['Japanese']!), who: 'cem');
          final grammar = actorOf(all['Grammar']!);
          final named = await write(
            '<p>What is a particle?</p><p>I never know.</p>',
            to: grammar,
          );
          final posted = await write(
            '<p>Which book?</p>',
            to: grammar,
            title: 'A good book on it',
          );
          final summaries = {
            for (final each in await listAs(ada)) each.title: each,
          };
          expect(summaries.keys, {'What is a particle?', 'A good book on it'});
          final question = summaries['What is a particle?']!;
          expect(question.asker!.handle, 'bob@mastodon.example');
          expect(question.target.item, studysets.grammar.uuid);
          expect(
            await endpoints.discussions.list(
              signedIn(ada),
              await publicId(),
              topic: studysets.grammar.uuid,
            ),
            hasLength(2),
          );
          expect(
            await endpoints.discussions.list(
              signedIn(ada),
              await publicId(),
              topic: studysets.katakana.uuid,
            ),
            isEmpty,
          );
          expect(
            [
              for (final each in heard)
                if (each.type == 'Announce') ?each.objectId,
            ],
            containsAll([named, posted]),
          );
          // Ada answers it from Halkyon.
          heard.clear();
          final answer = await endpoints.discussion.answer(
            signedIn(ada),
            question.questionId,
            jsonEncode(rich('A little word.')),
          );
          await settle();
          expect(
            heard.firstWhere((each) => each.type == 'Create').object!.id,
            addressOf(answer),
          );
          final page = await questionPage(
            session,
            all['Grammar']!.name,
            question.questionId.uuid,
          );
          expect(page.status, 200);
          expect(page.html, contains('A little word.'));
          expect(page.html, contains('$named'));
          expect(page.html, isNot(contains('I never know.')));
        });

        test("a question's page is served over HTTP", () async {
          await published();
          final question = await ask();
          final name = all['Grammar']!.name;
          final (status, html) = await get('/s/$name/${question.uuid}');
          expect(status, 200);
          expect(html, contains('Why &lt;は&gt;?'));
          expect((await get('/s/$name/nothing')).$1, 404);
          expect((await get('/s/$name/${question.uuid}/more')).$1, 404);
        });

        test('what somebody elsewhere changes or deletes is changed and '
            'deleted here, by nobody else', () async {
          await published();
          final question = await ask();
          final answered = await write('<p>One</p>', on: addressOf(question));
          final id = mastodon.addresses.objectAt(answered)!;
          Note changed(String html) => Note(
            id: id,
            publishedAt: DateTime.now(),
            editedAt: DateTime.now(),
            text: NoteText(html: html),
            inReplyTo: (
              object: addressOf(question),
              author: actorOf(all['Grammar']!),
            ),
          );
          await mastodon.posts.edit(
            '',
            sender: 'cem',
            note: changed('<p>Cem was here</p>'),
            audience: const Audience.public(),
          );
          await settle();
          expect(
            (await readAs(ada, question)).answers.single.body,
            contains('One'),
          );
          await mastodon.posts.edit(
            '',
            sender: 'bob',
            note: changed('<p>Two</p>'),
            audience: const Audience.public(),
          );
          await settle();
          final edited = (await readAs(ada, question)).answers.single;
          expect(edited.body, contains('Two'));
          expect(edited.editedAt, isNotNull);

          final to = Audience.public(actors: {actorOf(all['Grammar']!)});
          await mastodon.posts.delete('', sender: 'cem', id: id, audience: to);
          await settle();
          expect((await readAs(ada, question)).answers, hasLength(1));
          await mastodon.posts.delete('', sender: 'bob', id: id, audience: to);
          await settle();
          expect((await readAs(ada, question)).answers, isEmpty);
        });

        test('whoever deletes their account elsewhere is gone here, and what '
            'others replied to them stays', () async {
          await published();
          final question = await ask();
          await bobFollows(await actorOfBella());
          await write('<p>Bob says</p>', on: addressOf(question));
          final answer = (await readAs(ada, question)).answers.single;
          await endpoints.discussion.comment(
            signedIn(ada),
            answer.id,
            'Thank you',
          );
          await mastodon.deleteActor('', 'bob');
          await settle();
          final view = await readAs(ada, question);
          expect(view.answers.single.deleted, isTrue);
          expect(view.answers.single.by, isNull);
          expect(view.answers.single.url, isNull);
          expect(view.answers.single.body, isEmpty);
          expect(view.comments.single.body, 'Thank you');
          expect(
            await FediversePost.db.count(
              session,
              where: (t) => t.remote.notEquals(null),
            ),
            0,
          );
        });

        group('nothing is taken in', () {
          Future<void> expectNothingUnder(UuidValue question) async {
            final view = await readAs(ada, question);
            expect(view.answers, isEmpty);
            expect(view.comments, isEmpty);
          }

          test('that is not for everyone', () async {
            await published();
            final question = await ask();
            await bobFollows(await actorOfBella());
            final bellas = await actorOfBella();
            for (final audience in [
              Audience.only({bellas}),
              Audience.followers(actors: {bellas}),
            ]) {
              await write(
                '<p>Between us</p>',
                on: addressOf(question),
                audience: audience,
              );
              await write(
                '<p>Between us</p>',
                to: actorOf(all['Grammar']!),
                audience: audience,
              );
            }
            await expectNothingUnder(question);
            expect(await listAs(ada), hasLength(1));
          });

          test('from whom the author, or who is answered, blocked', () async {
            await published();
            final question = await ask();
            await write('<p>One</p>', on: addressOf(question));
            await write('<p>Two</p>', on: addressOf(question), who: 'cem');
            expect((await readAs(ada, question)).answers, hasLength(2));

            await endpoints.inbox.block(
              signedIn(ada),
              'bob@mastodon.example',
            );
            await endpoints.inbox.block(
              signedIn(bella),
              'cem@mastodon.example',
            );
            // What the author's block hides, it hides from everyone, on the
            // web too; another's from themself.
            expect(
              (await readAs(bella, question)).answers,
              isEmpty,
            );
            expect(
              (await readAs(ada, question)).answers.single.by!.handle,
              'cem@mastodon.example',
            );
            await write('<p>Three</p>', on: addressOf(question));
            await write('<p>Four</p>', on: addressOf(question), who: 'cem');
            await write('<p>Five</p>', to: actorOf(all['Grammar']!));
            expect(await listAs(ada), hasLength(1));
            expect(await FediversePost.db.count(session), 3);
            expect(await mayFollow(actorOf(all['Grammar']!)), isFalse);
          });

          test('from a server an operator blocked, and what is here already '
              'is hidden while it is', () async {
            await published();
            final question = await ask();
            final answered = await write('<p>One</p>', on: addressOf(question));
            await endpoints.federationOperator.blockServer(
              operator(),
              'mastodon.example',
            );
            await expectNothingUnder(question);
            await write('<p>Two</p>', on: answered);
            await endpoints.federationOperator.unblockServer(
              operator(),
              'mastodon.example',
            );
            final view = await readAs(ada, question);
            expect(view.answers, hasLength(1));
            expect(view.comments, isEmpty);
          });

          test('under what not everyone may see', () async {
            await published();
            final question = await ask();
            await endpoints.federation.choose(signedIn(bella), false);
            await write('<p>One</p>', on: addressOf(question));
            await endpoints.federation.choose(signedIn(bella), true);
            await endpoints.discussion.hide(signedIn(ada), question, true);
            await write('<p>Two</p>', on: addressOf(question));
            await endpoints.discussion.hide(signedIn(ada), question, false);
            await choose(isOn: false);
            await write('<p>Three</p>', on: addressOf(question));
            await write('<p>Four</p>', to: actorOf(all['Grammar']!));
            await choose(isOn: true);
            await endpoints.publish.withdraw(signedIn(ada), studysets.root);
            await write('<p>Five</p>', on: addressOf(question));
            await write('<p>Six</p>', to: actorOf(all['Grammar']!));
            await expectNothingUnder(question);
            expect(await listAs(ada), hasLength(1));
          });

          test('beyond what one person may write in an hour', () async {
            await published();
            final question = await ask();
            for (var i = 0; i < maxPostsAnHour + 1; i++) {
              await write('<p>$i</p>', on: addressOf(question));
            }
            expect(
              (await readAs(ada, question)).answers,
              hasLength(maxPostsAnHour),
            );
          });

          test('beyond what one person may change in an hour', () async {
            await published();
            await bobFollows(actorOf(all['Japanese']!));
            final question = await ask();
            final id = await write('<p>0</p>', on: addressOf(question));
            heard.clear();
            for (var i = 1; i <= maxEditsAnHour + 5; i++) {
              await mastodon.posts.edit(
                '',
                sender: 'bob',
                note: Note(
                  id: id.pathSegments.last,
                  publishedAt: DateTime.now(),
                  editedAt: DateTime.now(),
                  inReplyTo: (
                    object: addressOf(question),
                    author: await actorOfBella(),
                  ),
                  text: NoteText(html: '<p>$i</p>'),
                ),
                audience: const Audience.public(),
              );
            }
            await settle();
            // Somewhat fewer, as the other tests' count too.
            final taken = heard.where((each) => each.type == 'Announce').length;
            expect(
              taken,
              inInclusiveRange(maxEditsAnHour - 10, maxEditsAnHour),
            );
            expect(
              (await readAs(ada, question)).answers.single.body,
              contains('"$taken"'),
            );
          });

          test('that says nothing', () async {
            await published();
            final question = await ask();
            await write('<p> </p>', on: addressOf(question));
            await write('', to: actorOf(all['Grammar']!));
            await expectNothingUnder(question);
            expect(await listAs(ada), hasLength(1));
          });
        });

        test('who is not visible stays within Halkyon, with whatever is under '
            'what they write', () async {
          await published(isBellaVisible: false);
          await bobFollows(actorOf(all['Japanese']!));
          final question = await ask();
          final answer = await endpoints.discussion.answer(
            signedIn(ada),
            question,
            jsonEncode(rich('Topic.')),
          );
          await settle();
          expect(heard, isEmpty);
          for (final post in [question, answer]) {
            expect((await read(addressOf(post))).status, 404);
          }
          expect(
            (await questionPage(
              session,
              all['Grammar']!.name,
              question.uuid,
            )).status,
            404,
          );
          expect(await FediversePost.db.count(session), 0);

          // Nor does it come out once she is.
          await endpoints.federation.choose(signedIn(bella), true);
          expect((await read(addressOf(question))).status, 404);
          await endpoints.discussion.edit(
            signedIn(bella),
            question,
            jsonEncode(rich('Still mine')),
          );
          await settle();
          expect(heard, isEmpty);
        });

        test(
          'nothing is told about a studyset whose author is not visible',
          () async {
            await published(isAdaVisible: false);
            await bobFollows(await actorOfBella());
            final question = await ask();
            await settle();
            expect(heard, isEmpty);
            expect((await read(addressOf(question))).status, 404);
          },
        );

        test('a question its author hides is taken out of the studysets, and '
            'shown again with it', () async {
          await published();
          await bobFollows(actorOf(all['Grammar']!));
          final question = await ask();
          await settle();
          heard.clear();
          await endpoints.discussion.hide(signedIn(ada), question, true);
          await settle();
          final undone = heard.single;
          expect(undone.type, 'Undo');
          expect(undone.senderId, actorOf(all['Grammar']!));
          expect(undone.object!.uri('object'), addressOf(question));
          expect((await read(addressOf(question))).status, 404);
          heard.clear();
          await endpoints.discussion.hide(signedIn(ada), question, false);
          await settle();
          expect(heard.single.objectId, addressOf(question));
          expect((await read(addressOf(question))).status, 200);
        });

        test('its page shows what those here who are visible wrote', () async {
          await published();
          final carl = await newPerson('carl');
          final question = await ask();
          final name = all['Grammar']!.name;
          final answer = await endpoints.discussion.answer(
            signedIn(ada),
            question,
            jsonEncode(rich('It is <the> topic.')),
          );
          await endpoints.discussion.answer(
            signedIn(carl),
            question,
            jsonEncode(rich('Only for Halkyon')),
          );
          await endpoints.discussion.comment(signedIn(bella), answer, 'Oh!');
          await write('<p>From Bob</p>', on: addressOf(question));
          final page = await questionPage(session, name, question.uuid);
          expect(page.status, 200);
          expect(page.html, contains('<h1>Why &lt;は&gt;?</h1>'));
          expect(page.html, contains('It is &lt;the&gt; topic.'));
          expect(page.html, contains('Oh!'));
          expect(page.html, contains('1 reply from the fediverse'));
          expect(page.html, isNot(contains('Only for Halkyon')));
          expect(page.html, isNot(contains('From Bob')));
          expect(
            (await questionPage(
              session,
              name,
              question.uuid,
              acceptLanguage: 'de',
            )).html,
            contains('1 Antwort aus dem Fediverse'),
          );
          expect(
            (await questionPage(
              session,
              name,
              question.uuid,
              accept: 'application/activity+json',
            )).location,
            '${addressOf(question)}',
          );
          expect(
            (await questionPage(session, 'other-name', question.uuid)).location,
            'https://halkyon.example/s/$name/$question',
          );
          for (final missing in ['', 'x', const Uuid().v4(), answer.uuid]) {
            expect((await questionPage(session, name, missing)).status, 404);
          }
          await endpoints.federation.choose(signedIn(bella), false);
          expect(
            (await questionPage(session, name, question.uuid)).status,
            404,
          );
        });

        test('what somebody wrote is reported, with its page', () async {
          await published();
          await bobFollows(actorOf(all['Grammar']!));
          final question = await ask();
          expect(await report([addressOf(question)], text: 'Rude'), 202);
          final reported = (await waiting()).single;
          expect(reported.handle, 'bella');
          expect(reported.about.single.title, 'Why <は>?');
          expect(
            reported.about.single.pageUrl,
            'https://halkyon.example/s/${all['Grammar']!.name}/$question',
          );
        });

        test('go with the person, everywhere', () async {
          await published();
          await bobFollows(actorOf(all['Grammar']!));
          final question = await ask();
          await write('<p>One</p>', on: addressOf(question));
          await settle();
          heard.clear();
          await deletePerson(session, bella);
          await settle();
          expect((await read(addressOf(question))).status, 404);
          expect(
            heard.any(
              (each) => each.type == 'Delete' && each.sender == null,
            ),
            isTrue,
          );
          expect(await listAs(ada), hasLength(1));
        });
      });

      group('Following', () {
        late UuidValue bella;

        setUp(() async {
          bella = await newPerson('bella');
          await endpoints.federation.choose(signedIn(bella), true);
        });

        tearDown(() async {
          // DELETE FROM "feed_post": what nobody here wrote.
          await FeedPost.db.deleteWhere(session, where: (t) => t.id > 0);
        });

        /// Posts and boosts others passed on are read, and all is delivered.
        Future<void> settleAll() async {
          await settle();
          while (await readDuePosts(pod) > 0) {}
        }

        Future<FeedSource> follow(String address, {UuidValue? who}) async {
          final source = await endpoints.feed.follow(
            signedIn(who ?? bella),
            address,
          );
          await settle();
          return source;
        }

        Future<List<FeedItem>> feed({UuidValue? who, String? source}) async =>
            (await endpoints.feed.posts(
              signedIn(who ?? bella),
              source: source,
            )).items;

        Future<List<String?>> titles({UuidValue? who}) async => [
          for (final item in await feed(who: who)) item.title,
        ];

        Uri actorAt(String name) => mastodon.addresses.actor(name);

        Matcher refused(FeedRefusal reason) => throwsA(
          isA<FeedRefusedException>().having(
            (it) => it.reason,
            'reason',
            reason,
          ),
        );

        var written = 0;

        Note noteOf(
          String text, {
          String? id,
          String? title,
          Uri? group,
          Uri? replyTo,
          DateTime? editedAt,
        }) => Note(
          id: id ?? 'posts-${written++}',
          type: title == null ? NoteType.note : NoteType.page,
          title: title,
          group: group,
          publishedAt: DateTime.utc(2026, 12, 3),
          editedAt: editedAt,
          inReplyTo: replyTo == null
              ? null
              : (object: replyTo, author: actorAt('cem')),
          text: NoteText(html: text),
        );

        /// [who] on Mastodon posts [note].
        Future<Uri> post(
          Note note, {
          String who = 'bob',
          Audience audience = const Audience.public(),
        }) async {
          mastodonians.posts[note.id] = mastodon.posts.documentOf(
            note,
            sender: who,
            audience: audience,
          );
          await mastodon.posts.post(
            '',
            sender: who,
            note: note,
            audience: audience,
          );
          await settleAll();
          return mastodon.addresses.object(note.id);
        }

        /// The one published part titled [title], as `@name`.
        Future<String> nameOfPart(String title) async =>
            '@${(await parts())[title]!.name}';

        test('a post that names a studyset of its own server has that one '
            'asked for anew, in a minute', () async {
          final long = DateTime.utc(2099);
          Future<Duration> agoAfter(String host, {String? passedOnBy}) async {
            final address = StudysetAddress(host, 'nihongo-ab23');
            final kept = await ElsewhereStudyset.db.insertRow(
              session,
              ElsewhereStudyset(
                publicId: UuidValue.fromString(address.id),
                address: '$address',
                listing: '{}',
                checkedAt: long,
              ),
            );
            final note = noteOf('<p><a href="${address.page}">New</a></p>');
            if (passedOnBy == null) {
              await post(note);
            } else {
              mastodonians.posts[note.id] = mastodon.posts.documentOf(
                note,
                sender: 'cem',
                audience: const Audience.public(),
              );
              await mastodon.posts.boost(
                '',
                sender: passedOnBy,
                object: mastodon.addresses.object(note.id),
                author: actorAt('cem'),
              );
              await settleAll();
            }
            final row = await ElsewhereStudyset.db.findById(session, kept.id!);
            await ElsewhereStudyset.db.deleteRow(session, row!);
            return DateTime.now().toUtc().difference(row.checkedAt);
          }

          await follow('@bob@mastodon.example');
          final inAMinute = allOf(
            greaterThan(listingLifetime - const Duration(seconds: 61)),
            lessThan(listingLifetime),
          );
          expect(await agoAfter('mastodon.example'), inAMinute);
          expect(
            await agoAfter('mastodon.example', passedOnBy: 'bob'),
            inAMinute,
          );
          expect(await agoAfter('other.example'), lessThan(Duration.zero));
        });

        test('somebody elsewhere: their posts are shown to who follows them '
            'and nobody else, with what becomes of them', () async {
          final source = await follow('@bob@mastodon.example');
          expect(source.name, '@bob@mastodon.example');
          expect(source.here, isFalse);
          final [followed] = await endpoints.feed.sources(signedIn(bella));
          expect(followed.accepted, isTrue);
          expect(
            await mastodon.followers('', 'bob'),
            hasLength(1),
            reason: 'Bob sees that somebody follows him.',
          );

          final uri = await post(
            noteOf(
              '<p>Read <a href="https://news.example/a">this</a>'
              '<script>x</script></p>',
              id: 'one',
            ),
          );
          final [item] = await feed();
          expect(item.kind, 'post');
          expect(item.by!.handle, 'bob@mastodon.example');
          expect(item.through, isEmpty);
          expect(item.url, '$uri');
          expect(item.link, 'https://news.example/a');
          expect(item.studysetAddress, isNull);
          expect(item.body, allOf(contains('this'), isNot(contains('script'))));
          expect(item.writtenAt, DateTime.utc(2026, 12, 3));
          expect(await feed(who: ada), isEmpty);
          expect(await endpoints.feed.sources(signedIn(ada)), isEmpty);

          await mastodon.posts.edit(
            '',
            sender: 'bob',
            note: noteOf(
              '<p>Better</p>',
              id: 'one',
              editedAt: DateTime.utc(2026, 12, 4),
            ),
            audience: const Audience.public(),
          );
          await settleAll();
          expect((await feed()).single.body, contains('Better'));

          await mastodon.posts.delete(
            '',
            sender: 'bob',
            id: 'one',
            audience: const Audience.public(),
          );
          await settleAll();
          expect(await feed(), isEmpty);
        });

        group('with the bell on', () {
          setUp(
            () => signInNotified(session, sessionBuilder, endpoints, bella),
          );

          tearDown(() => newsDue(session));

          Future<List<FeedItem>> news(UuidValue who) =>
              endpoints.news.posts(signedIn(who));

          Future<void> ring(FeedSource source, {bool on = true}) =>
              endpoints.feed.notify(signedIn(bella), source.source, on: on);

          test('what comes from then on is news, once it can be shown, until '
              'it is off again', () async {
            final bob = await follow('@bob@mastodon.example');
            final club = await follow('@club@mastodon.example');
            expect(club.notifies, isFalse);
            await post(noteOf('<p>Before</p>'));
            expect(await newsDue(session), isEmpty);

            await ring(bob);
            expect(
              {
                for (final source in await endpoints.feed.sources(
                  signedIn(bella),
                ))
                  source.name: source.notifies,
              },
              {'@bob@mastodon.example': true, '@club@mastodon.example': false},
            );
            expect(await news(bella), isEmpty);
            await post(noteOf('<p>After</p>'));
            expect(await newsDue(session), {bella});
            expect((await news(bella)).single.body, contains('After'));
            expect(await feed(), hasLength(2));

            // The club's bell is off; on, it rings once the post is read.
            final note = noteOf('<p>Passed on</p>');
            mastodonians.posts[note.id] = mastodon.posts.documentOf(
              note,
              sender: 'cem',
              audience: const Audience.public(),
            );
            Future<void> boost() => mastodon.posts.boost(
              '',
              sender: 'club',
              object: mastodon.addresses.object(note.id),
              author: actorAt('cem'),
            );
            await ring(club);
            await boost();
            await settle();
            expect(await newsDue(session), isEmpty, reason: 'Not read yet.');
            await settleAll();
            expect(await newsDue(session), {bella});
            expect(await news(bella), hasLength(2));

            await ring(bob, on: false);
            await ring(club, on: false);
            await post(noteOf('<p>Quietly</p>'));
            expect(await newsDue(session), isEmpty);
            expect(await news(bella), isEmpty);
          });

          test("is news to nobody else, nor of what isn't followed", () async {
            await choose(isOn: true);
            final bob = await follow('@bob@mastodon.example');
            await ring(bob);
            await follow('@bob@mastodon.example', who: ada);
            await signInNotified(session, sessionBuilder, endpoints, ada);
            await post(noteOf('<p>Hello</p>'));
            expect(await newsDue(session), {bella});
            expect(await news(ada), isEmpty);

            await endpoints.feed.unfollow(signedIn(ada), bob.source);
            await expectLater(
              () => endpoints.feed.notify(signedIn(ada), bob.source, on: true),
              throwsA(isA<NotFoundException>()),
            );
            await expectLater(
              () => endpoints.feed.notify(
                signedIn(bella, anonymous: true),
                bob.source,
                on: false,
              ),
              throwsA(anything),
            );
            expect(await news(bella), hasLength(1));
          });

          test('is news for two days', () async {
            await ring(await follow('@bob@mastodon.example'));
            await post(noteOf('<p>Hello</p>'));
            expect(
              await withClock(
                Clock.fixed(clock.now().add(const Duration(days: 3))),
                () => news(bella),
              ),
              isEmpty,
            );
            expect(await feed(), hasLength(1));
          });
        });

        test('replies are not shown, nor what is not for everyone', () async {
          await follow('@bob@mastodon.example');
          final first = await post(noteOf('<p>First</p>'));
          await post(noteOf('<p>A reply</p>', replyTo: first));
          await post(
            noteOf('<p>For friends</p>'),
            audience: const Audience.followers(),
          );
          expect((await feed()).single.body, contains('First'));
          expect(await FeedPost.db.count(session), 1);
        });

        test('unfollowed, their server is told and nothing of theirs is '
            'kept', () async {
          final source = await follow('https://mastodon.example/ap/actors/bob');
          await post(noteOf('<p>Hello</p>'));
          await endpoints.feed.unfollow(signedIn(ada), source.source);
          expect(await feed(), hasLength(1), reason: 'Not theirs to end.');

          await endpoints.feed.unfollow(signedIn(bella), source.source);
          await settle();
          expect(await endpoints.feed.sources(signedIn(bella)), isEmpty);
          expect(await mastodon.followers('', 'bob'), isEmpty);
          expect(await feed(), isEmpty);
          await post(noteOf('<p>Later</p>'));
          await forgetOldPosts(session);
          expect(await FeedPost.db.count(session), 0);
        });

        test('what a community passes on is read from where it was written, '
            'whatever the community says it says', () async {
          final club = await follow('@club@mastodon.example');
          expect(club.kind, 'group');
          final note = noteOf('<p>Truly</p>', title: 'A title');
          final uri = mastodon.addresses.object(note.id);
          mastodonians.posts[note.id] = mastodon.posts.documentOf(
            note,
            sender: 'cem',
            audience: const Audience.public(),
          );
          await mastodon.posts.passOn(
            '',
            sender: 'club',
            activity: {
              'id': 'https://mastodon.example/ap/activities/x',
              'type': 'Create',
              'actor': '${actorAt('cem')}',
              'object': {
                'id': '$uri',
                'type': 'Page',
                'attributedTo': '${actorAt('cem')}',
                'name': 'Forged',
                'content': 'Forged',
              },
            },
          );
          await settle();
          expect(await feed(), isEmpty, reason: 'Not read yet.');
          await settleAll();
          final [item] = await feed();
          expect(item.title, 'A title');
          expect(item.body, contains('Truly'));
          expect(item.by!.handle, 'cem@mastodon.example');
          expect(item.through, ['The club']);

          final boost = await mastodon.posts.boost(
            '',
            sender: 'club',
            object: uri,
            author: actorAt('cem'),
          );
          await settleAll();
          expect(await feed(), hasLength(1), reason: 'Once is enough.');
          await mastodon.posts.unboost(
            '',
            sender: 'club',
            activity: boost,
            object: uri,
            author: actorAt('cem'),
          );
          await settleAll();
        });

        test('what a community takes back is gone, and what can not be read is '
            'never shown', () async {
          await follow('@club@mastodon.example');
          final note = noteOf('<p>Hm</p>');
          final uri = mastodon.addresses.object(note.id);
          mastodonians.posts[note.id] = mastodon.posts.documentOf(
            note,
            sender: 'cem',
            audience: const Audience.public(),
          );
          Future<Uri> boost(Uri object) async {
            final activity = await mastodon.posts.boost(
              '',
              sender: 'club',
              object: object,
              author: actorAt('cem'),
            );
            await settleAll();
            return activity;
          }

          final activity = await boost(uri);
          expect(await feed(), hasLength(1));
          await mastodon.posts.unboost(
            '',
            sender: 'club',
            activity: activity,
            object: uri,
            author: actorAt('cem'),
          );
          await settleAll();
          expect(await feed(), isEmpty);

          await boost(mastodon.addresses.object('gone'));
          expect(await feed(), isEmpty);
          await boost(Uri.parse('https://down.example/posts/1'));
          expect(await feed(), isEmpty);
          final waiting = await FeedPost.db.findFirstRow(
            session,
            where: (t) => t.uri.equals('https://down.example/posts/1'),
          );
          expect(
            waiting!.dueAt!.isAfter(DateTime.now().toUtc()),
            isTrue,
            reason: 'Tried again later.',
          );
        });

        test('nobody sends more than so much an hour to who follows '
            'them', () async {
          final source = await follow('@bob@mastodon.example');
          for (var i = 0; i < maxEntriesAnHour; i++) {
            final kept = await FeedPost.db.insertRow(
              session,
              FeedPost(uri: 'https://x.example/$i', writtenAt: DateTime.now()),
            );
            await FeedEntry.db.insertRow(
              session,
              FeedEntry(
                postId: kept.id!,
                source: source.source,
                at: DateTime.now().toUtc(),
              ),
            );
          }
          await post(noteOf('<p>One more</p>'));
          expect(await feed(), isEmpty);
        });

        test('somebody here: the first release of each studyset; a studyset: '
            'every release, and the questions in it and what is inside of '
            'it', () async {
          await choose(isOn: true);
          final person = await follow('@ada');
          expect(person.here, isTrue);
          expect(person.accepted, isTrue);
          expect(person.name, '@ada@${halkyon.accountDomain}');
          final studysets = await japanese();
          await publish(studysets.root, notes: 'Begun.');
          final [first] = await feed();
          expect(first.kind, 'release');
          expect(first.title, 'Japanese');
          expect(first.body, contains('Begun.'));
          expect(first.by!.handle, 'ada');
          expect(first.through, isEmpty);
          expect(first.version, 1);

          await card(studysets.root);
          await publish(studysets.root);
          expect(await feed(), hasLength(1), reason: 'Only the first.');

          final root = await endpoints.feed.followStudyset(
            signedIn(bella),
            first.publicId!,
          );
          expect(root.kind, 'studyset');
          expect(root.name, startsWith(await nameOfPart('Japanese')));
          expect(
            (await feed(source: root.source)).map((each) => each.version),
            [2, 1],
          );
          final cara = await newPerson('cara');
          await endpoints.federation.choose(signedIn(cara), true);
          final question = await endpoints.discussion.ask(
            signedIn(cara),
            first.publicId!,
            DiscussionTarget(
              kind: 'studyset',
              item: studysets.katakana.uuid,
              version: 1,
            ),
            'Why ツ?',
            jsonEncode(rich('Well?')),
          );
          final asked = (await feed()).first;
          expect(asked.kind, 'question');
          expect(asked.questionId, question);
          expect(asked.title, 'Why ツ?');
          expect(asked.studysetTitle, 'Japanese › Grammar › Katakana');
          expect(asked.by!.handle, 'cara');
          expect(asked.through, ['Japanese']);

          // As it is when it is shown, not as it was.
          await endpoints.discussion.hide(signedIn(ada), question, true);
          expect(await titles(), isNot(contains('Why ツ?')));
          await endpoints.discussion.hide(signedIn(ada), question, false);
          expect(await titles(), contains('Why ツ?'));
          await endpoints.federation.choose(signedIn(cara), false);
          expect(await titles(), isNot(contains('Why ツ?')));
          await endpoints.federation.choose(signedIn(cara), true);
          await choose(isOn: false);
          expect(await feed(), isEmpty);
          await choose(isOn: true);
          expect(await feed(), hasLength(3));
          await endpoints.discussion.delete(signedIn(cara), question);
          expect(await titles(), isNot(contains('Why ツ?')));
        });

        test('a studyset inside one followed is switched off with what is '
            'inside of it, for one person alone', () async {
          await choose(isOn: true);
          final studysets = await japanese();
          final published = await publish(studysets.root);
          final root = await follow(await nameOfPart('Japanese'));
          await endpoints.feed.follow(
            signedIn(
              await newPerson('cara').then((cara) async {
                await endpoints.federation.choose(signedIn(cara), true);
                return cara;
              }),
            ),
            await nameOfPart('Japanese'),
          );
          final cara = people.last;
          Future<List<(String, int, bool)>> branches() async => [
            for (final branch in await endpoints.feed.branches(
              signedIn(bella),
              root.source,
            ))
              (branch.title, branch.depth, branch.shown),
          ];
          expect(await branches(), [
            ('Grammar', 1, true),
            ('Katakana', 2, true),
          ]);

          Future<void> ask(UuidValue about, String title) =>
              endpoints.discussion.ask(
                signedIn(cara),
                published.publicId,
                DiscussionTarget(
                  kind: 'studyset',
                  item: about.uuid,
                  version: 1,
                ),
                title,
                jsonEncode(rich('Well?')),
              );
          await ask(studysets.root, 'On Japanese');
          await ask(studysets.katakana, 'On Katakana');
          final all = await titles();
          expect(all, containsAll(['On Japanese', 'On Katakana']));

          final grammar = '${actorOf((await parts())['Grammar']!)}';
          await endpoints.feed.showBranch(
            signedIn(bella),
            root.source,
            grammar,
            shown: false,
          );
          expect(await branches(), [
            ('Grammar', 1, false),
            ('Katakana', 2, false),
          ]);
          expect(await titles(), contains('On Japanese'));
          expect(await titles(), isNot(contains('On Katakana')));
          expect(await titles(who: cara), contains('On Katakana'));
          // Followed for itself, it is shown again.
          final katakana = await follow(await nameOfPart('Katakana'));
          expect(await titles(), contains('On Katakana'));
          await endpoints.feed.unfollow(signedIn(bella), katakana.source);

          await endpoints.feed.showBranch(
            signedIn(bella),
            root.source,
            grammar,
            shown: true,
          );
          expect(await titles(), all);

          final missing = throwsA(isA<NotFoundException>());
          await expectLater(
            endpoints.feed.showBranch(
              signedIn(ada),
              root.source,
              grammar,
              shown: false,
            ),
            missing,
          );
          await expectLater(
            endpoints.feed.showBranch(
              signedIn(bella),
              root.source,
              'https://mastodon.example/ap/actors/club',
              shown: false,
            ),
            missing,
          );
          expect(
            await endpoints.feed.branches(signedIn(ada), root.source),
            isEmpty,
          );
        });

        test('a studyset of another Halkyon likewise', () async {
          final nihongo = await follow('@nihongo@mastodon.example');
          expect(nihongo.kind, 'studyset');
          final [branch] = await endpoints.feed.branches(
            signedIn(bella),
            nihongo.source,
          );
          expect(branch.title, 'Bunpou');
          expect(branch.topic, '${actorAt('bunpou')}');

          Future<void> ask(String title) async {
            final note = noteOf(
              '<p>?</p>',
              title: title,
              group: actorAt('bunpou'),
            );
            mastodonians.posts[note.id] = mastodon.posts.documentOf(
              note,
              sender: 'cem',
              audience: const Audience.public(),
            );
            await mastodon.posts.boost(
              '',
              sender: 'nihongo',
              object: mastodon.addresses.object(note.id),
              author: actorAt('cem'),
            );
            await settleAll();
          }

          await ask('One');
          expect(await titles(), ['One']);
          await endpoints.feed.showBranch(
            signedIn(bella),
            nihongo.source,
            branch.topic,
            shown: false,
          );
          await ask('Two');
          expect(await titles(), isEmpty);
        });

        test('there is more the further one reads, each once', () async {
          final source = await follow('@bob@mastodon.example');
          final now = DateTime.now().toUtc();
          for (var i = 0; i < feedPageSize + 5; i++) {
            final kept = await FeedPost.db.insertRow(
              session,
              FeedPost(
                uri: 'https://mastodon.example/$i',
                remote: source.source,
                host: 'mastodon.example',
                name: '@bob@mastodon.example',
                title: '$i',
                writtenAt: now,
              ),
            );
            await FeedEntry.db.insertRow(
              session,
              // Several at the same moment.
              FeedEntry(
                postId: kept.id!,
                source: source.source,
                at: now.subtract(Duration(seconds: i ~/ 3)),
              ),
            );
          }
          final first = await endpoints.feed.posts(signedIn(bella));
          expect(first.items, hasLength(feedPageSize));
          final rest = await endpoints.feed.posts(
            signedIn(bella),
            after: first.next,
          );
          expect(rest.next, isNull);
          expect(
            {
              for (final item in [...first.items, ...rest.items]) item.title,
            },
            hasLength(feedPageSize + 5),
          );
          expect(
            (await endpoints.feed.posts(signedIn(bella), after: 'x')).items,
            hasLength(feedPageSize),
          );
        });

        test('somebody who moves is followed where they are', () async {
          await follow('@bob@mastodon.example');
          mastodonians.movedTo = actorAt('cem');
          await mastodon.moveActor('', 'bob', actorAt('cem'));
          await settle();
          final [source] = await endpoints.feed.sources(signedIn(bella));
          expect(source.name, '@cem@mastodon.example');
          expect(source.accepted, isTrue);
          await post(noteOf('<p>Here now</p>'), who: 'cem');
          expect((await feed()).single.body, contains('Here now'));
        });

        test('blocked people and servers are shown no more', () async {
          await follow('@bob@mastodon.example');
          await post(noteOf('<p>Hello</p>'));
          await FederationBlock.db.insertRow(
            session,
            FederationBlock(
              authUserId: bella,
              remote: '${actorAt('bob')}',
              name: '@bob@mastodon.example',
              createdAt: DateTime.now().toUtc(),
            ),
          );
          expect(await feed(), isEmpty);
          await endpoints.federation.unblock(
            signedIn(bella),
            '${actorAt('bob')}',
          );
          expect(await feed(), hasLength(1));

          final operator = sessionBuilder.copyWith(
            authentication: AuthenticationOverride.authenticationInfo(
              ada.uuid,
              {identified, instanceOperator},
            ),
          );
          await endpoints.federationOperator.blockServer(
            operator,
            'mastodon.example',
          );
          expect(await feed(), isEmpty);
          expect(await endpoints.feed.sources(signedIn(bella)), isEmpty);
          expect(await FeedPost.db.count(session), 0);
          await expectLater(
            follow('@bob@mastodon.example'),
            refused(FeedRefusal.notFound),
          );
        });

        /// What Mastodon heard of the replies of people here.
        List<Map<String, Object?>> heardOfReplies(String type) => [
          for (final activity in heard)
            if (activity.type == type &&
                '${activity.objectId}'.contains('/replies/'))
              activity.object?.json ?? const {},
        ];

        test('a post is answered for everyone, and the answer taken '
            'back', () async {
          await follow('@bob@mastodon.example');
          final uri = await post(noteOf('<p>Hello</p>'));
          final id = (await feed()).single.id;
          final reply = await endpoints.feed.reply(
            signedIn(bella),
            id,
            ' Is <b>that</b> so? ',
          );
          await settle();
          final sent = heardOfReplies('Create').single;
          expect(sent['inReplyTo'], '$uri');
          expect(sent['content'], contains('&lt;b&gt;'));
          expect(
            sent['tag'],
            contains(containsPair('href', '${actorAt('bob')}')),
          );
          expect((await feed()).single.replies.single.text, reply.text);
          expect(reply.text, 'Is <b>that</b> so?');

          Future<int> status() async => (await network.send(
            HttpMessage(
              method: 'GET',
              uri: halkyon.addresses.object('replies/${reply.id.uuid}'),
              headers: const {'accept': activityJson},
            ),
          )).status;
          expect(await status(), 200);
          await endpoints.federation.choose(signedIn(bella), false);
          expect(await status(), isNot(200), reason: 'Bella is not visible.');
          await endpoints.federation.choose(signedIn(bella), true);

          await expectLater(
            endpoints.feed.deleteReply(signedIn(ada), reply.id),
            throwsA(isA<NotFoundException>()),
            reason: 'Not theirs to delete.',
          );
          // Listed for who wrote it, also once the post is shown no more.
          final second = await endpoints.feed.reply(signedIn(bella), id, 'Ah');
          await endpoints.feed.unfollow(
            signedIn(bella),
            '${actorAt('bob')}',
          );
          final listed = await endpoints.feed.replies(signedIn(bella));
          expect(listed.map((each) => each.text), ['Ah', reply.text]);
          expect(listed.first.to, '@bob@mastodon.example');
          expect(listed.first.post, '$uri');
          expect(
            (await endpoints.feed.replies(
              signedIn(bella),
              after: second.id,
            )).single.id,
            reply.id,
          );
          expect(await endpoints.feed.replies(signedIn(ada)), isEmpty);
          await endpoints.feed.deleteReply(signedIn(bella), reply.id);
          await settle();
          expect(heardOfReplies('Delete'), hasLength(1));
          expect(await status(), isNot(200));
          expect(
            (await endpoints.feed.replies(signedIn(bella))).single.id,
            second.id,
          );
        });

        test('an answer in a community goes there too', () async {
          await follow('@club@mastodon.example');
          final note = noteOf('<p>Truly</p>', title: 'A title');
          mastodonians.posts[note.id] = mastodon.posts.documentOf(
            note,
            sender: 'cem',
            audience: const Audience.public(),
          );
          await mastodon.posts.boost(
            '',
            sender: 'club',
            object: mastodon.addresses.object(note.id),
            author: actorAt('cem'),
          );
          await settleAll();
          await endpoints.feed.reply(
            signedIn(bella),
            (await feed()).single.id,
            'Yes',
          );
          await settle();
          final sent = heardOfReplies('Create').first;
          expect(sent['audience'], '${actorAt('club')}');
          expect(
            [...sent['to']! as List, ...sent['cc']! as List],
            containsAll(['${actorAt('club')}', '${actorAt('cem')}']),
          );
        });

        test('nobody answers what they are not shown, unseen, nothing, or '
            'without end', () async {
          final source = await follow('@bob@mastodon.example');
          await post(noteOf('<p>Hello</p>'));
          final id = (await feed()).single.id;
          Future<FeedReply> reply(UuidValue who, [String text = 'Hi']) =>
              endpoints.feed.reply(signedIn(who), id, text);

          await expectLater(reply(ada), refused(FeedRefusal.notVisible));
          await choose(isOn: true);
          await expectLater(reply(ada), refused(FeedRefusal.notFound));
          for (final text in ['  ', 'x' * 601]) {
            await expectLater(
              reply(bella, text),
              throwsA(isA<DiscussionRefusedException>()),
            );
          }
          // A question here is answered in its discussion.
          final root = await publish((await japanese()).root);
          await endpoints.feed.followStudyset(signedIn(bella), root.publicId);
          for (var i = 0; i < 30; i++) {
            await reply(bella, '$i');
          }
          await expectLater(reply(bella), refused(FeedRefusal.tooOften));
          await endpoints.federationOperator.blockServer(
            operator(),
            'mastodon.example',
          );
          await expectLater(reply(bella), refused(FeedRefusal.notFound));
          await endpoints.federationOperator.unblockServer(
            operator(),
            'mastodon.example',
          );
          await endpoints.feed.unfollow(signedIn(bella), source.source);
          await expectLater(reply(bella), refused(FeedRefusal.notFound));
        });

        test('answers can be reported, and go with who wrote them', () async {
          await follow('@bob@mastodon.example');
          await post(noteOf('<p>Hello</p>'));
          final reply = await endpoints.feed.reply(
            signedIn(bella),
            (await feed()).single.id,
            'Nonsense',
          );
          await settle();
          expect(
            await report([
              halkyon.addresses.object('replies/${reply.id.uuid}'),
            ]),
            202,
          );
          final waits = (await waiting()).single;
          expect(waits.account, bella);
          expect(waits.about.single.title, 'Nonsense');

          heard.clear();
          await endpoints.feed.unfollow(
            signedIn(bella),
            (await endpoints.feed.sources(signedIn(bella))).single.source,
          );
          await settle();
          await deletePerson(session, bella);
          people.remove(bella);
          await settle();
          expect(await FediverseReply.db.count(session), 0);
          expect(
            heard.map((activity) => activity.type),
            contains('Delete'),
            reason: 'Bob, whom they answered, is told that they are gone.',
          );
        });

        test('who wrote a post is blocked from it, by who is shown '
            'it alone', () async {
          await choose(isOn: true);
          await follow('@bob@mastodon.example', who: ada);
          await follow('@bob@mastodon.example');
          await post(noteOf('<p>Hello</p>'));
          final id = (await feed()).single.id;
          final cara = await newPerson('cara');
          await expectLater(
            endpoints.feed.block(signedIn(cara), id),
            throwsA(isA<NotFoundException>()),
          );

          await endpoints.feed.block(signedIn(bella), id);
          await settle();
          expect(await feed(), isEmpty);
          expect(await endpoints.feed.sources(signedIn(bella)), isEmpty);
          expect(
            (await endpoints.federation.blocked(signedIn(bella))).single.name,
            '@bob@mastodon.example',
          );
          expect(await feed(who: ada), hasLength(1), reason: 'Not for Ada.');
          expect(await endpoints.federation.blocked(signedIn(ada)), isEmpty);
        });

        group("A post's replies", () {
          /// [who] on Mastodon wrote [note], which nobody sends here.
          Uri keep(Note note, {String who = 'cem', Audience? audience}) {
            mastodonians.posts[note.id] = mastodon.posts.documentOf(
              note,
              sender: who,
              audience: audience ?? const Audience.public(),
            );
            return mastodon.addresses.object(note.id);
          }

          /// Bob's post says that [replies] are on its first page and [more]
          /// on the next, as Mastodon does.
          Future<Uri> postWith(List<Uri> replies, {List<Uri>? more}) async {
            final uri = await post(noteOf('<p>Hello</p>', id: 'hello'));
            final next = mastodon.addresses.object('hello-next');
            mastodonians.posts['hello']!['replies'] = {
              'type': 'Collection',
              'first': {
                'type': 'CollectionPage',
                'items': ['$uri', for (final reply in replies) '$reply'],
                if (more != null) 'next': '$next',
              },
            };
            mastodonians.posts['hello-next'] = {
              'id': '$next',
              'type': 'CollectionPage',
              'items': [for (final reply in more ?? const <Uri>[]) '$reply'],
            };
            return uri;
          }

          final hello = Uri.parse('https://mastodon.example/ap/objects/hello');

          Future<FeedThread> thread({UuidValue? who, int? id}) async =>
              await endpoints.feed.thread(
                signedIn(who ?? bella),
                id ?? (await feed()).single.id,
              );

          Future<List<String>> said({UuidValue? who}) async => [
            for (final comment in (await thread(who: who)).comments)
              RegExp(
                '"insert":"([^"]*)"',
              ).firstMatch(comment.body)!.group(1)!,
          ];

          /// Asks again as if it were a while later.
          Future<void> later() async {
            // UPDATE "feed_post" SET "repliesAt" = NULL
            await FeedPost.db.updateWhere(
              session,
              columnValues: (t) => [t.repliesAt(null)],
              where: (t) => t.id > 0,
            );
            // UPDATE "feed_comment" SET "askedAt" = NULL
            await FeedComment.db.updateWhere(
              session,
              columnValues: (t) => [t.askedAt(null)],
              where: (t) => t.id > 0,
            );
          }

          setUp(() async {
            await follow('@bob@mastodon.example');
          });

          tearDown(
            () => FeedComment.db.deleteWhere(
              session,
              where: (t) => t.id > 0,
            ),
          );

          test('are read from where they were written, page by page, only '
              'when somebody asks, and not again at once', () async {
            final one = keep(noteOf('<p>One</p>', id: 'one', replyTo: hello));
            final two = keep(noteOf('<p>Two</p>', id: 'two', replyTo: one));
            await postWith([one], more: [two]);
            network.sent.clear();
            await feed();
            expect(network.sent, isEmpty);

            final read = await thread();
            expect(read.post.url, isNotNull);
            expect(read.comments.map((each) => each.by.handle), [
              'cem@mastodon.example',
              'cem@mastodon.example',
            ]);
            expect(read.comments.map((each) => each.to), [
              null,
              '@cem@mastodon.example',
            ]);
            expect(read.comments.first.url, '$one');
            expect(await said(), ['One', 'Two']);

            network.sent.clear();
            await thread();
            expect(network.sent, isEmpty);
          });

          test('are nothing that is not one: not for everyone, to something '
              'else, or by somebody else', () async {
            final secret = keep(
              noteOf('<p>Psst</p>', id: 'secret', replyTo: hello),
              audience: const Audience.followers(),
            );
            final other = keep(
              noteOf(
                '<p>Beside it</p>',
                id: 'other',
                replyTo: Uri.parse('https://mastodon.example/elsewhere'),
              ),
            );
            final alone = keep(noteOf('<p>A post</p>', id: 'alone'));
            final forged = keep(
              noteOf('<p>Forged</p>', id: 'forged', replyTo: hello),
            );
            mastodonians.posts['forged']!['attributedTo'] =
                'https://other.example/users/dan';
            await postWith([
              secret,
              other,
              alone,
              forged,
              Uri.parse('https://nowhere.example/x'),
            ]);
            expect(await said(), isEmpty);
          });

          test('that change or go do so here', () async {
            final one = keep(noteOf('<p>One</p>', id: 'one', replyTo: hello));
            await postWith([one]);
            expect(await said(), ['One']);

            keep(noteOf('<p>Uno</p>', id: 'one', replyTo: hello));
            await later();
            expect(await said(), ['Uno']);

            mastodonians.posts.remove('one');
            await later();
            expect(await said(), isEmpty);
          });

          test('are shown to nobody who is not shown the post', () async {
            await postWith([]);
            final id = (await feed()).single.id;
            await expectLater(
              thread(who: ada, id: id),
              throwsA(isA<NotFoundException>()),
            );
            await expectLater(
              endpoints.feed.thread(sessionBuilder, id),
              throwsA(isA<ServerpodUnauthenticatedException>()),
            );
            expect(await endpoints.feed.links(signedIn(ada)), isEmpty);
          });

          test('are answered, by whoever is shown them, and what is answered '
              'to that is seen', () async {
            await choose(isOn: true);
            await follow('@bob@mastodon.example', who: ada);
            final one = keep(noteOf('<p>One</p>', id: 'one', replyTo: hello));
            await postWith([one]);
            final comment = (await thread()).comments.single;
            final id = (await feed()).single.id;

            final mine = await endpoints.feed.reply(
              signedIn(bella),
              id,
              'Is it?',
              comment: comment.id,
            );
            await settle();
            final sent = heardOfReplies('Create').single;
            expect(sent['inReplyTo'], '$one');
            expect(
              sent['tag'],
              contains(containsPair('href', '${actorAt('cem')}')),
            );

            // Cem answers, which only Bella's server is told.
            final answer = noteOf(
              '<p>It is</p>',
              id: 'answer',
              replyTo: halkyon.addresses.object('replies/${mine.id.uuid}'),
            );
            await post(
              answer,
              who: 'cem',
              audience: Audience.public(
                actors: {
                  halkyon.addresses.actor(
                    (await FederatedPerson.db.findFirstRow(
                      session,
                      where: (t) => t.authUserId.equals(bella),
                    ))!.actorId.uuid,
                  ),
                },
              ),
            );
            expect(await feed(), hasLength(1), reason: 'No post of its own.');
            final read = await thread();
            final [first, last, hers] = read.comments;
            expect(first.to, isNull);
            expect(hers.mine!.id, mine.id);
            expect(hers.to, '@cem@mastodon.example');
            expect(hers.by.handle, 'bella');
            expect(last.to, '@bella');

            // Ada sees it too, but it isn't hers.
            final adas = await thread(who: ada);
            expect(adas.comments, hasLength(3));
            expect(adas.comments.where((it) => it.mine != null), isEmpty);
            // Unless Bella isn't visible, or they blocked each other.
            await endpoints.federation.choose(signedIn(bella), false);
            expect((await thread(who: ada)).comments, hasLength(2));
            await endpoints.federation.choose(signedIn(bella), true);
            await endpoints.inbox.block(signedIn(ada), 'bella');
            expect((await thread(who: ada)).comments, hasLength(2));
          });

          test('to something else, or unseen, are not answered', () async {
            await choose(isOn: true);
            final one = keep(noteOf('<p>One</p>', id: 'one', replyTo: hello));
            await postWith([one]);
            final comment = (await thread()).comments.single.id!;
            final id = (await feed()).single.id;
            for (final (who, comment) in [
              (ada, comment),
              (bella, comment + 1),
            ]) {
              await expectLater(
                endpoints.feed.reply(
                  signedIn(who),
                  id,
                  'Hi',
                  comment: comment,
                ),
                refused(FeedRefusal.notFound),
              );
              await expectLater(
                endpoints.feed.blockCommenter(signedIn(who), id, comment),
                throwsA(isA<NotFoundException>()),
              );
            }
          });

          test('by who is blocked show no more, for who blocked them or, '
              'where an operator did, for everyone', () async {
            await choose(isOn: true);
            await follow('@bob@mastodon.example', who: ada);
            final one = keep(noteOf('<p>One</p>', id: 'one', replyTo: hello));
            await postWith([one]);
            final comment = (await thread()).comments.single.id!;
            await endpoints.feed.blockCommenter(
              signedIn(bella),
              (await feed()).single.id,
              comment,
            );
            expect(await said(), isEmpty);
            expect(await said(who: ada), ['One']);
            expect(
              (await endpoints.federation.blocked(
                signedIn(bella),
              )).single.name,
              '@cem@mastodon.example',
            );
            await endpoints.federationOperator.blockServer(
              operator(),
              'mastodon.example',
            );
            expect(await FeedComment.db.count(session), 0);
            await endpoints.federationOperator.unblockServer(
              operator(),
              'mastodon.example',
            );
          });

          test('that a community passes on are known without asking its '
              'server', () async {
            await follow('@club@mastodon.example');
            final uri = await post(noteOf('<p>Hello</p>', id: 'hello'));
            final one = keep(noteOf('<p>One</p>', id: 'one', replyTo: uri));
            await mastodon.publish(
              '',
              sender: 'club',
              type: 'Announce',
              object: {
                'id': 'https://mastodon.example/activities/1',
                'type': 'Create',
                'actor': '${actorAt('cem')}',
                'object': mastodonians.posts['one'],
              },
              audience: const Audience.public(),
            );
            await settleAll();
            expect(await feed(), hasLength(1), reason: 'It is no post.');
            expect((await FeedComment.db.find(session)).single.uri, '$one');
            expect(await said(), ['One']);
          });

          test('are forgotten with the post', () async {
            await postWith([
              keep(noteOf('<p>One</p>', id: 'one', replyTo: hello)),
            ]);
            await thread();
            await endpoints.feed.unfollow(
              signedIn(bella),
              '${actorAt('bob')}',
            );
            await forgetOldPosts(session);
            expect(await FeedPost.db.count(session), 0);
            expect(await FeedComment.db.count(session), 0);
          });

          test('are found from the page the post is about', () async {
            final note = noteOf(
              '<p>Read <a href="https://news.example/a">this</a></p>',
            );
            final uri = await post(note);
            final link = (await endpoints.feed.links(signedIn(bella))).single;
            expect(link.id, (await feed()).single.id);
            expect(link.by.handle, 'bob@mastodon.example');
            expect(link.link, 'https://news.example/a');
            expect(link.url, '$uri');
          });
        });

        test('what can not be read is not tried for ever', () async {
          final now = DateTime.now().toUtc();
          // INSERT INTO "feed_post" …: one that broke each time so far.
          await FeedPost.db.insertRow(
            session,
            FeedPost(
              uri: 'https://mastodon.example/ap/objects/x',
              writtenAt: now,
              dueAt: now,
              attempts: 6,
            ),
          );
          expect(await readDuePosts(pod), 0);
          expect(await FeedPost.db.count(session), 0);
        });

        test('an agent is shown as one', () async {
          final federated = await FederatedPerson.db.findFirstRow(
            session,
            where: (t) => t.authUserId.equals(bella),
          );
          Future<String> type() async => (await mastodon.remoteActor(
            '',
            halkyon.addresses.actor(federated!.actorId.uuid),
          )).type;
          // INSERT INTO "agent_account" …: Bella is an agent of Ada's.
          await AgentAccount.db.insertRow(
            session,
            AgentAccount(
              agentId: bella,
              ownerId: ada,
              name: 'Bella',
              createdAt: DateTime.now().toUtc(),
            ),
          );
          expect(await type(), 'Service');
        });

        test('it all goes with the person who follows, and with who is '
            'followed', () async {
          await follow('@bob@mastodon.example');
          await deletePerson(session, bella);
          people.remove(bella);
          await settle();
          expect(await FeedFollow.db.count(session), 0);
          expect(await mastodon.followers('', 'bob'), isEmpty);

          await choose(isOn: true);
          await follow('@bob@mastodon.example', who: ada);
          await post(noteOf('<p>Hello</p>'));
          await mastodon.deleteActor('', 'bob');
          await settle();
          expect(await feed(who: ada), isEmpty);
          expect(await FeedFollow.db.count(session), 0);
          expect(await FeedPost.db.count(session), 0);
        });

        test('nobody follows who may not, or whom they may not', () async {
          await expectLater(
            follow('@bob@mastodon.example', who: ada),
            refused(FeedRefusal.notVisible),
          );
          await choose(isOn: true);
          for (final (address, reason) in [
            ('', FeedRefusal.notFound),
            ('nobody', FeedRefusal.notFound),
            ('@nobody@mastodon.example', FeedRefusal.notFound),
            ('https://mastodon.example/nobody', FeedRefusal.notFound),
            ('https://halkyon.example/about', FeedRefusal.notFound),
            ('@bob@down.example', FeedRefusal.notReached),
            ('@bella', FeedRefusal.own),
          ]) {
            await expectLater(follow(address), refused(reason));
          }
          await endpoints.federation.choose(signedIn(bella), true);
          final cara = await newPerson('cara');
          await expectLater(
            follow('@cara'),
            refused(FeedRefusal.notFound),
            reason: 'Cara is not visible.',
          );
          await endpoints.federation.choose(signedIn(cara), true);
          await endpoints.inbox.block(signedIn(cara), 'bella');
          await expectLater(follow('@cara'), refused(FeedRefusal.notFound));
          await choose(isOn: false);
          final hidden = await publish((await japanese()).root);
          for (final studyset in [hidden.publicId, const Uuid().v4obj()]) {
            await expectLater(
              endpoints.feed.followStudyset(signedIn(bella), studyset),
              refused(FeedRefusal.notFound),
            );
          }
          await choose(isOn: true);
          expect(await FeedFollow.db.count(session), 0);

          final denied = throwsA(
            anyOf(
              isA<ServerpodUnauthenticatedException>(),
              isA<ServerpodInsufficientAccessException>(),
            ),
          );
          for (final caller in [
            sessionBuilder,
            signedIn(bella, anonymous: true),
          ]) {
            await expectLater(endpoints.feed.posts(caller), denied);
            await expectLater(endpoints.feed.sources(caller), denied);
            await expectLater(endpoints.feed.follow(caller, '@ada'), denied);
            await expectLater(
              endpoints.feed.followStudyset(caller, hidden.publicId),
              denied,
            );
            await expectLater(endpoints.feed.unfollow(caller, 'x'), denied);
            await expectLater(endpoints.feed.reply(caller, 1, 'x'), denied);
            await expectLater(endpoints.feed.replies(caller), denied);
            await expectLater(endpoints.feed.block(caller, 1), denied);
            await expectLater(
              endpoints.feed.deleteReply(caller, hidden.publicId),
              denied,
            );
            await expectLater(endpoints.feed.branches(caller, 'x'), denied);
            await expectLater(
              endpoints.feed.showBranch(caller, 'x', 'y', shown: true),
              denied,
            );
          }

          useFederation(pod, federates: false);
          await expectLater(follow('@ada'), refused(FeedRefusal.notOffered));
          expect(await feed(), isEmpty);
          expect(await endpoints.feed.sources(signedIn(bella)), isEmpty);
        });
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
                // Whoever has a domain has every server below it.
                host: i.isEven ? 'mastodon.example' : 'a$i.mastodon.example',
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
