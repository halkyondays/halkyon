import 'dart:async';
import 'dart:convert';

import 'package:halkyone_federation_server/federation.dart';
import 'package:halkyone_federation_server/halkyone_federation_server.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'support/servers.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'A pod and another server, over HTTP',
    rollbackDatabase: RollbackDatabase.disabled,
    (sessionBuilder, _) {
      late Session session;
      late LocalNetwork network;
      late FederationServer<FederationContext> pod;
      late OtherServer other;
      var isFailing = false;
      var writes = 0;
      var visitors = 0;
      var visitor = '';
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
          // More than any other test here sends.
          senderLimit: const SenderLimit(burst: 100, perMinute: 1),
          visitorLimit: VisitorLimit(
            const SenderLimit(burst: 100, perMinute: 1),
            visitorOf: (_) => visitor,
          ),
          listeners: {
            'Create': (context, activity) async {
              // Whatever a host writes of its own.
              await FederationBlockedDomain.db.insertRow(
                context.session,
                FederationBlockedDomain(
                  domain: 'heard${writes++}.invalid',
                  createdAt: DateTime.now(),
                ),
                transaction: context.transaction,
              );
              if (isFailing) {
                throw StateError('The listener fails.');
              }
              heard.add(activity);
            },
          },
        );
        addFederationRoutes(session.serverpod);
        // The helper started the pod before it had a route, and so without its
        // web server.
        await session.serverpod.webServer.start();
        network.ports['one.example'] = session.serverpod.webServer.port!;
      });
      // Both servers anew each time: one that remembers the other's old keys
      // refuses its new ones.
      setUp(() async {
        isFailing = false;
        visitor = '${visitors++}';
        heard.clear();
        other = await OtherServer.start(network, 'two.example');
      });
      tearDown(() async {
        await other.stop();
        await forgetEverything(session);
      });
      tearDownAll(() => network.close());

      /// Delivers on both servers until nothing is due.
      Future<void> settle() async {
        while (await pod.deliverDue(
                  (action) => session.serverpod.withSession(
                    (session) => action(session.federation()),
                  ),
                ) +
                await other.deliver() >
            0) {}
      }

      Future<void> bobFollowsAda() async {
        await other.server.follow('', 'id-bob', ada());
        await settle();
      }

      Future<void> adaFollowsBob() async {
        await pod.follow(session.federation(), 'id-ada', other.bob);
        await settle();
      }

      Future<Uri> post(
        String id, {
        Transaction? transaction,
        Audience audience = const Audience.public(),
      }) => pod.publish(
        session.federation(transaction),
        sender: 'id-ada',
        type: 'Create',
        object: {
          'id': '${pod.addresses.object(id)}',
          'type': 'Note',
          'content': 'Hello',
        },
        audience: audience,
      );

      Future<void> bobPosts(String id) => other.server.publish(
        '',
        sender: 'id-bob',
        type: 'Create',
        object: {
          'id': '${other.server.addresses.object(id)}',
          'type': 'Note',
          'content': 'Hello, Ada',
        },
        audience: const Audience.public(),
      );

      Future<HttpAnswer> ask(
        String method,
        String path, {
        Map<String, String> headers = const {},
        String body = '',
      }) => network.send(
        HttpMessage(
          method: method,
          uri: Uri.parse('https://one.example$path'),
          headers: headers,
          body: utf8.encode(body),
        ),
      );

      test('the pod is found by name and says what it runs', () async {
        final found = await other.server.findActor('', '@Ada@one.example');
        expect(found?.id, ada());
        expect(found?.username, 'ada');
        final finger = await ask(
          'GET',
          '/.well-known/webfinger?resource=acct:ada@one.example',
        );
        expect(finger.status, 200);
        expect(
          finger.headers['content-type'],
          startsWith('application/jrd+json'),
        );
        expect(finger.headers['access-control-allow-origin'], '*');
        final actor = await ask('GET', '/ap/actors/id-ada');
        expect(actor.headers['content-type'], startsWith(activityJson));
        final info = await ask('GET', '/nodeinfo/2.1');
        expect(info.headers['content-type'], contains('schema/2.1#'));
        expect((await ask('GET', '/.well-known/nodeinfo')).status, 200);
        expect((await ask('HEAD', '/ap/actors/id-ada')).status, 200);
      });

      test('who follows here is sent what is posted here', () async {
        await bobFollowsAda();
        expect(
          (await other.server.following('', 'id-bob', ada()))?.isAccepted,
          isTrue,
        );
        final address = await post('1');
        await settle();
        expect(other.heard.single.activity.id, address);
        expect(other.heard.single.object?.text('content'), 'Hello');
        expect((await ask('GET', address.path)).status, 200);
        expect(await ActivityPubDelivery.db.count(session), 0);
      });

      test('who is followed from here is heard, once', () async {
        await adaFollowsBob();
        expect(
          await pod.localFollowersOf(session.federation(), other.bob),
          {'id-ada'},
        );
        await bobPosts('1');
        await settle();
        expect(heard.single.senderId, other.bob);
        expect(heard.single.object?.text('content'), 'Hello, Ada');
        expect(await FederationBlockedDomain.db.count(session), 1);
      });

      test('what the host fails on leaves nothing, and comes again', () async {
        await adaFollowsBob();
        isFailing = true;
        await bobPosts('1');
        await other.deliver();
        expect(await FederationBlockedDomain.db.count(session), 0);
        expect(
          await ActivityPubReceived.db.count(
            session,
            where: (t) => t.activity.like('%two.example%') & t.inbox.equals(''),
          ),
          0,
        );
        expect(other.store.waiting, 1, reason: 'To be tried again.');
      });

      test('what is posted in a transaction goes out if it holds', () async {
        await bobFollowsAda();
        await expectLater(
          session.db.transaction((transaction) async {
            await post('never', transaction: transaction);
            throw const FormatException('The host fails.');
          }),
          throwsFormatException,
        );
        await session.db.transaction(
          (transaction) => post('held', transaction: transaction),
        );
        await settle();
        expect(
          other.heard.single.objectId,
          pod.addresses.object('held'),
        );
      });

      test('what is for one alone is served to nobody', () async {
        final address = await post('1', audience: Audience.only({other.bob}));
        await settle();
        expect(other.heard.single.activity.isPublic, isFalse);
        expect((await ask('GET', address.path)).status, 404);
      });

      test('who is deleted here is gone', () async {
        await bobFollowsAda();
        await pod.deleteActor(session.federation(), 'id-ada');
        await settle();
        expect(other.heard.single.type, 'Delete');
        expect((await ask('GET', '/ap/actors/id-ada')).status, 410);
      });

      test('nothing unproven, too large or of another kind is taken', () async {
        Future<int> send(
          String body, {
          String method = 'POST',
          String path = '/ap/inbox',
          String type = activityJson,
        }) async => (await ask(
          method,
          path,
          headers: {'content-type': type},
          body: body,
        )).status;
        final forged = jsonEncode({
          'id': '${other.bob}/creates/1',
          'type': 'Create',
          'actor': '${other.bob}',
          'object': '${other.bob}/notes/1',
        });

        expect(await send(forged), 401);
        expect(await send(forged, type: 'application/json'), 415);
        expect(await send('{'), 400);
        expect(await send(' ' * (maxInboxBytes + 1)), 413);
        expect(await send(forged, path: '/ap/actors/id-eve/inbox'), 404);
        expect((await ask('GET', '/ap/inbox')).status, 405);
        expect(heard, isEmpty);
        expect(await ActivityPubReceived.db.count(session), 0);
      });

      test('what is too large keeps nobody after it waiting', () async {
        // Over the same connection, as a proxy sends other people's requests:
        // about one in six was never answered while the rest of the body was
        // left on it.
        for (var i = 0; i < 40; i++) {
          for (final (body, status) in [
            (' ' * (maxInboxBytes + 1), 413),
            ('{', 400),
          ]) {
            final answer = await ask(
              'POST',
              '/ap/inbox',
              headers: {'content-type': activityJson},
              body: body,
            ).timeout(const Duration(seconds: 10));
            expect(answer.status, status);
          }
        }
      });

      test('a server sending too much is told when to come back', () async {
        final three = await OtherServer.start(network, 'three.example');
        addTearDown(three.stop);
        await three.server.follow('', 'id-bob', ada());
        network.answers.clear();
        for (var i = 0; i < 104; i++) {
          await three.server.publish(
            '',
            sender: 'id-bob',
            type: 'Create',
            object: {
              'id': '${three.server.addresses.object('$i')}',
              'type': 'Note',
              'content': '<p>Hello<script>alert(1)</script></p>',
            },
            audience: Audience.public(actors: {ada()}),
          );
        }
        await three.deliver();
        while (await three.deliver() > 0) {}

        // One more where the test takes a minute.
        expect(heard.length, inInclusiveRange(99, 100));
        expect(heard.first.object?.html('content'), '<p>Hello</p>');
        final refused = network.answers.where((it) => it.status == 429);
        expect(refused, isNotEmpty);
        for (final answer in refused) {
          expect(
            int.parse(answer.headers['retry-after']!),
            inInclusiveRange(1, 61),
          );
        }
      });

      test('a visitor asking too much is told when to come back, and nobody '
          'else', () async {
        const finger = '/.well-known/webfinger?resource=acct:ada@one.example';
        final nosy = visitor;
        final answers = await [
          for (var i = 0; i < 120; i++) ask('GET', finger),
        ].wait;
        // One more where the test takes a minute.
        expect(
          answers.where((it) => it.status == 200).length,
          inInclusiveRange(100, 101),
        );
        final refused = answers.where((it) => it.status == 429);
        expect(
          int.parse(refused.first.headers['retry-after']!),
          inInclusiveRange(1, 61),
        );
        // What proves nobody is refused too, unread.
        expect((await ask('POST', '/ap/inbox', body: '{')).status, 429);

        visitor = 'another';
        expect((await ask('GET', finger)).status, 200);
        visitor = nosy;
        expect((await ask('GET', finger)).status, 429);
      });

      test('what a server proves is its own is not counted for the address it '
          'comes from', () async {
        await adaFollowsBob();
        visitor = 'theirs';
        for (var i = 0; i < 75; i++) {
          expect((await ask('POST', '/ap/inbox', body: '{')).status, 415);
        }
        // More than are left, though not at once.
        for (var i = 0; i < 40; i++) {
          await bobPosts('$i');
        }
        await settle();
        expect(heard, hasLength(40));
      });

      test('a server blocked is refused, though it signs', () async {
        await adaFollowsBob();
        await pod.blockDomain(session.federation(), 'two.example');
        expect(await ActivityPubFollowing.db.count(session), 0);
        await bobPosts('1');
        await settle();
        expect(heard, isEmpty);
        expect(other.store.waiting, 0, reason: 'Refused for good.');
      });

      test('the worker delivers what is posted, by itself', () async {
        await bobFollowsAda();
        final workers = [
          for (var i = 0; i < 2; i++)
            FederationWorker.start(
              session.serverpod,
              interval: const Duration(milliseconds: 50),
            ),
        ];
        addTearDown(() => [for (final worker in workers) worker.stop()].wait);
        for (var i = 0; i < 30; i++) {
          await post('$i');
        }
        final end = DateTime.now().add(const Duration(seconds: 20));
        while (other.heard.length < 30 && DateTime.now().isBefore(end)) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
        expect(other.heard, hasLength(30));
        expect(await ActivityPubDelivery.db.count(session), 0);
      });
    },
  );
}
