import 'package:halkyone_federation_server/federation.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'support/servers.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'A pod that wants what is asked of it signed',
    rollbackDatabase: RollbackDatabase.disabled,
    (sessionBuilder, _) {
      late Session session;
      late LocalNetwork network;
      late FederationServer<FederationContext> pod;
      late OtherServer two;
      late OtherServer three;
      final heard = <ReceivedActivity>[];

      Uri ada() => pod.addresses.actor('id-ada');

      setUpAll(() async {
        session = sessionBuilder.build();
        network = LocalNetwork();
        pod = HalkyoneFederation.configure(
          session.serverpod,
          origin: Uri.parse('https://one.example'),
          actors: People({'ada'}),
          software: Software(name: 'test', version: '1.0'),
          transport: network,
          requiresSignedReads: true,
          listeners: {
            for (final type in ['Create', 'Move'])
              type: (_, activity) async => heard.add(activity),
          },
        );
        addFederationRoutes(session.serverpod);
        // The helper started the pod before it had a route, and so without its
        // web server.
        await session.serverpod.webServer.start();
        network.ports['one.example'] = session.serverpod.webServer.port!;
      });
      setUp(() async {
        heard.clear();
        two = await OtherServer.start(
          network,
          'two.example',
          requiresSignedReads: true,
        );
        three = await OtherServer.start(network, 'three.example');
      });
      tearDown(() async {
        await two.stop();
        await three.stop();
        await forgetEverything(session);
      });
      tearDownAll(() => network.close());

      Future<void> settle() async {
        while (await pod.deliverDue(
                  (action) => session.serverpod.withSession(
                    (session) => action(session.federation()),
                  ),
                ) +
                await two.deliver() +
                await three.deliver() >
            0) {}
      }

      Future<bool?> adaFollows(Uri actor) async => (await pod.following(
        session.federation(),
        'id-ada',
        actor,
      ))?.isAccepted;

      Future<void> adaFollowsBob() async {
        await pod.follow(session.federation(), 'id-ada', two.bob);
        await settle();
        expect(await adaFollows(two.bob), isTrue);
      }

      test('only who signs, and is not blocked, is given anything', () async {
        final unsigned = await network.send(
          HttpMessage(
            method: 'GET',
            uri: ada(),
            headers: const {'accept': activityJson},
          ),
        );
        expect(unsigned.status, 401);
        expect(unsigned.body, isEmpty);

        expect((await two.server.fetch('', ada())).id, ada());
        expect(network.answers.last.headers['cache-control'], isNotNull);

        await pod.blockDomain(session.federation(), 'two.example');
        await expectLater(
          two.server.fetch('', ada()),
          throwsA(isA<FetchException>()),
        );
        expect(network.answers.last.status, 403);
        expect((await three.server.fetch('', ada())).id, ada());
      });

      test('what somebody typed reaches who it names', () async {
        final text = await two.server.posts.compose(
          '',
          'Hi @ada@one.example <3',
        );
        expect(text.mentions.single.actor, ada());
        final note = Note(id: '1', text: text, publishedAt: DateTime.now());
        await two.server.posts.post(
          '',
          sender: 'id-bob',
          note: note,
          audience: const Audience.public(),
        );
        await settle();
        final object = heard.single.object!;
        expect(object.html('content'), endsWith('</span> &lt;3</p>'));
        expect(pod.posts.addressedHere(object), {'id-ada'});
      });

      test('who is followed takes their followers along', () async {
        await adaFollowsBob();
        two.people.moved['bob'] = three.bob;
        three.people.aliases['bob'] = {two.bob};
        await two.server.moveActor('', 'id-bob', three.bob);
        await settle();
        expect(heard.single.type, 'Move');
        expect(await adaFollows(three.bob), isTrue);
        expect(await adaFollows(two.bob), isNull);
      });

      test('nobody is taken along to who knows nothing of it', () async {
        await adaFollowsBob();
        two.people.moved['bob'] = three.bob;
        three.people.aliases['bob'] = {two.bob};
        // Said while it was so, and arriving when it isn't any more.
        await two.server.moveActor('', 'id-bob', three.bob);
        three.people.aliases.clear();
        await settle();
        expect(await adaFollows(three.bob), isNull);
        expect(await adaFollows(two.bob), isTrue);
      });
    },
  );
}
