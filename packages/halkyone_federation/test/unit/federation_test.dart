import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:halkyone_federation/halkyone_federation.dart';
import 'package:halkyone_federation/src/activitypub/outbox.dart'
    show deliveryDelay;
import 'package:halkyone_federation/testing.dart';
import 'package:test/test.dart';

import '../support/servers.dart';

void main() {
  // RSA keys take a second each to make: one for each side.
  late ActorKeys adaKeys;
  late ActorKeys bobKeys;

  setUpAll(() async => [adaKeys, bobKeys] = await [newKeys(), newKeys()].wait);

  late TestNetwork network;
  late TestServer one;
  late TestServer two;
  late String ada;
  late String bob;
  late DateTime now;

  setUp(() async {
    now = start;
    network = TestNetwork();
    one = TestServer(network, 'one.example');
    two = TestServer(network, 'two.example');
    ada = await one.person('ada', adaKeys);
    bob = await two.person('bob', bobKeys);
    await one.store.addIdentity('setup', instanceIdentifier, adaKeys);
    await two.store.addIdentity('setup', instanceIdentifier, bobKeys);
  });

  /// A test whose clock is [now].
  void timed(String name, Future<void> Function() body) =>
      test(name, () => withClock(Clock(() => now), body));

  Map<String, Object?> note(TestServer server, String id, String text) => {
    'id': '${server.server.addresses.object(id)}',
    'type': 'Note',
    'content': text,
  };

  Future<Uri> post(String id, {Audience audience = const Audience.public()}) =>
      one.server.publish(
        'app',
        sender: ada,
        type: 'Create',
        object: note(one, id, 'Hello'),
        audience: audience,
      );

  Future<void> bobFollowsAda() async {
    await two.server.follow('app', bob, one.actor(ada));
    await settle([one, two]);
  }

  /// What [two] answers to [request].
  Future<int> sendToTwo(HttpMessage request) async =>
      (await network.send(request)).status;

  /// An activity of ada's, as somebody would write it by hand.
  Map<String, Object?> like({String id = 'https://one.example/likes/1'}) => {
    '@context': activityStreamsContext,
    'id': id,
    'type': 'Like',
    'actor': '${one.actor(ada)}',
    'object': '${two.server.addresses.object('note')}',
  };

  HttpMessage signedByAda(
    Map<String, Object?> activity, {
    HttpSignatureStyle style = HttpSignatureStyle.cavage,
    DateTime? at,
  }) => signedPost(
    two.server.addresses.sharedInbox,
    activity,
    keyId: one.server.addresses.rsaKey(ada),
    key: RsaKeyPair.fromPem(adaKeys.rsaPem),
    style: style,
    at: at,
  );

  group('Being found', () {
    timed('WebFinger names the actor, by name and by address', () async {
      for (final resource in [
        'acct:ada@one.example',
        'acct:Ada@ONE.example',
        '${one.actor(ada)}',
      ]) {
        final answer = await one.get(
          '/.well-known/webfinger?resource=${Uri.encodeQueryComponent(resource)}',
        );
        expect(answer.status, 200, reason: resource);
        expect(answer.headers['content-type'], 'application/jrd+json');
        expect(answer.headers['access-control-allow-origin'], '*');
        expect(jsonOf(answer)['subject'], 'acct:ada@one.example');
        expect(jsonOf(answer)['links'], contains(containsPair('rel', 'self')));
      }
    });

    timed('WebFinger refuses what it is not asked rightly', () async {
      Future<int> status(String query) async =>
          (await one.get('/.well-known/webfinger$query')).status;

      expect(await status(''), 400);
      expect(await status('?resource='), 400);
      expect(await status('?resource=a&resource=b'), 400);
      expect(await status('?resource=acct:eve@one.example'), 404);
      expect(await status('?resource=acct:ada@two.example'), 404);
      expect(await status('?resource=https://two.example/ap/actors/$ada'), 404);
    });

    timed('names live on a domain of their own', () async {
      final split = TestServer(
        network,
        'api.three.example',
        accountDomain: 'three.example',
      );
      final eve = await split.person('eve', adaKeys);
      network.hosts['three.example'] = network.hosts['api.three.example']!;
      final found = await two.server.findActor('app', '@eve@three.example');
      expect(found?.id, split.actor(eve));
    });

    timed('NodeInfo says what runs here, in both versions', () async {
      final links = jsonOf(await one.get('/.well-known/nodeinfo'))['links'];
      expect(links, hasLength(2));
      final newest = await one.get('/nodeinfo/2.1');
      expect(newest.headers['content-type'], contains('schema/2.1#'));
      expect(jsonOf(newest), containsPair('protocols', ['activitypub']));
      expect(jsonOf(newest)['usage'], {
        'users': {'total': 1, 'activeMonth': 1},
      });
      expect((await one.get('/nodeinfo/9')).status, 404);
    });

    timed('an actor shows its keys, and browsers its page', () async {
      final answer = await one.get('/ap/actors/$ada');
      expect(answer.headers['content-type'], activityJson);
      final actor = RemoteActor.parse(jsonOf(answer))!;
      expect(actor.username, 'ada');
      expect(actor.sharedInbox, one.server.addresses.sharedInbox);
      expect(actor.publicKey('${actor.id}#main-key'), isNotNull);
      expect(
        actor.assertionKey(Uri.parse('${actor.id}#ed25519-key')),
        hasLength(32),
      );
      final page = await one.get(
        '/ap/actors/$ada',
        headers: const {'accept': 'text/html,*/*'},
      );
      expect(page.status, 303);
      expect(page.headers['location'], 'https://one.example/@ada');
    });

    timed('what is not there is not found, what is not ours is left', () async {
      for (final path in [
        '/ap/actors/nobody',
        '/ap/actors/a.b',
        '/ap/actors/$ada/secrets',
        '/ap/activities/none',
        '/ap/objects/none',
        '/ap/else',
      ]) {
        expect((await one.get(path)).status, 404, reason: path);
      }
      expect(
        await one.server.handle(
          'request',
          HttpMessage(
            method: 'GET',
            uri: Uri.parse('https://one.example/@ada'),
          ),
        ),
        isNull,
      );
      expect((await one.get('/ap/inbox')).status, 405);
    });
  });

  group('Following', () {
    timed('one who follows is accepted, and sent what is posted', () async {
      await bobFollowsAda();
      expect(
        (await two.server.following('app', bob, one.actor(ada)))?.isAccepted,
        isTrue,
      );
      expect(await one.server.followers('app', ada), hasLength(1));
      expect(await two.server.localFollowersOf('app', one.actor(ada)), {bob});

      final activity = await post('1');
      await settle([one, two]);
      final heard = two.heard.single;
      expect(heard.type, 'Create');
      expect(heard.activity.id, activity);
      expect(heard.senderId, one.actor(ada));
      expect(heard.recipient, isNull, reason: 'It came to the shared inbox.');
      expect(heard.object?.text('content'), 'Hello');
      expect(heard.object?.uri('attributedTo'), one.actor(ada));
      expect(heard.activity.isPublic, isTrue);
      expect(two.log, isEmpty);
    });

    timed('two followers on one server are sent one activity', () async {
      final eve = await two.person('eve', bobKeys);
      await bobFollowsAda();
      await two.server.follow('app', eve, one.actor(ada));
      await settle([one, two]);
      await post('1');
      expect(one.store.waiting, 1);
      await settle([one, two]);
      expect(two.heard, hasLength(1));
    });

    timed('one asked first waits, then follows once accepted', () async {
      one.people.actors[ada] = LocalActor(
        identifier: ada,
        username: 'ada',
        approvesFollowers: true,
      );
      await bobFollowsAda();
      expect(await one.server.followers('app', ada), isEmpty);
      expect(
        await one.server.followers('app', ada, isAccepted: false),
        hasLength(1),
      );
      await post('unseen');
      await settle([one, two]);
      expect(two.heard, isEmpty);

      await one.server.acceptFollower('app', ada, two.actor(bob));
      await settle([one, two]);
      expect(
        (await two.server.following('app', bob, one.actor(ada)))?.isAccepted,
        isTrue,
      );
      await post('seen');
      await settle([one, two]);
      expect(two.heard, hasLength(1));
    });

    timed('one who is not wanted is told no', () async {
      one.people.unwanted.add(two.actor(bob));
      await bobFollowsAda();
      expect(await one.server.followers('app', ada), isEmpty);
      expect(await two.server.following('app', bob, one.actor(ada)), isNull);
    });

    timed('one who unfollows, or is removed, is sent nothing more', () async {
      await bobFollowsAda();
      await two.server.unfollow('app', bob, one.actor(ada));
      await settle([one, two]);
      expect(await one.server.followers('app', ada), isEmpty);

      await bobFollowsAda();
      await one.server.removeFollower('app', ada, two.actor(bob));
      await settle([one, two]);
      expect(await two.server.following('app', bob, one.actor(ada)), isNull);
      await post('1');
      expect(one.store.waiting, 0);
    });

    timed('nobody but the one followed accepts', () async {
      final eve = await two.person('eve', bobKeys);
      one.people.actors[ada] = LocalActor(
        identifier: ada,
        username: 'ada',
        approvesFollowers: true,
      );
      await two.server.follow('app', bob, one.actor(ada));
      final follow = (await two.server.following('app', bob, one.actor(ada)))!;
      // Mallory, on a server of her own, answers in ada's place.
      final three = TestServer(network, 'three.example');
      final mallory = await three.person('mallory', adaKeys);
      final status = await sendToTwo(
        signedPost(
          two.server.addresses.sharedInbox,
          {
            'id': 'https://three.example/accept',
            'type': 'Accept',
            'actor': '${three.actor(mallory)}',
            'object': '${follow.activity}',
          },
          keyId: three.server.addresses.rsaKey(mallory),
          key: RsaKeyPair.fromPem(adaKeys.rsaPem),
        ),
      );
      expect(status, 202);
      expect(
        (await two.server.following('app', bob, one.actor(ada)))?.isAccepted,
        isFalse,
      );
      expect(eve, isNotEmpty);
    });

    timed('nobody but the follower takes a follow back', () async {
      await bobFollowsAda();
      final three = TestServer(network, 'three.example');
      final mallory = await three.person('mallory', bobKeys);
      final follow = (await one.server.followers('app', ada)).single;
      for (final object in <Object>[
        '${follow.activity}',
        {
          'id': '${follow.activity}',
          'type': 'Follow',
          'actor': '${two.actor(bob)}',
          'object': '${one.actor(ada)}',
        },
      ]) {
        await network.send(
          signedPost(
            one.server.addresses.sharedInbox,
            {
              'id': 'https://three.example/${object.hashCode}',
              'type': 'Undo',
              'actor': '${three.actor(mallory)}',
              'object': object,
            },
            keyId: three.server.addresses.rsaKey(mallory),
            key: RsaKeyPair.fromPem(bobKeys.rsaPem),
          ),
        );
      }
      expect(await one.server.followers('app', ada), hasLength(1));
    });
  });

  group('Trusting what comes in', () {
    for (final style in HttpSignatureStyle.values) {
      timed('signed by its sender, as ${style.name}: taken once', () async {
        final request = signedByAda(like(), style: style);
        expect(await sendToTwo(request), 202);
        expect(await sendToTwo(request), 202);
        expect(two.heard, hasLength(1));
        expect(two.heard.single.object, isNull);
        expect(
          two.heard.single.objectId,
          two.server.addresses.object('note'),
        );
      });
    }

    timed('not signed: refused, and nobody asked', () async {
      final request = HttpMessage(
        method: 'POST',
        uri: two.server.addresses.sharedInbox,
        headers: const {'content-type': activityJson},
        body: utf8.encode(jsonEncode(like())),
      );
      expect(await sendToTwo(request), 401);
      expect(network.sent, hasLength(1));
      expect(two.heard, isEmpty);
    });

    timed('signed with another key than the sender has: refused', () async {
      final request = signedPost(
        two.server.addresses.sharedInbox,
        like(),
        keyId: one.server.addresses.rsaKey(ada),
        key: RsaKeyPair.fromPem(bobKeys.rsaPem),
      );
      expect(await sendToTwo(request), 401);
      expect(two.heard, isEmpty);
    });

    timed(
      'signed by somebody else, on her server or another: refused',
      () async {
        final eve = await one.person('eve', bobKeys);
        final three = TestServer(network, 'three.example');
        final mallory = await three.person('mallory', bobKeys);
        for (final keyId in [
          one.server.addresses.rsaKey(eve),
          three.server.addresses.rsaKey(mallory),
        ]) {
          final request = signedPost(
            two.server.addresses.sharedInbox,
            like(),
            keyId: keyId,
            key: RsaKeyPair.fromPem(bobKeys.rsaPem),
          );
          expect(await sendToTwo(request), 401, reason: '$keyId');
        }
        expect(two.heard, isEmpty);
      },
    );

    for (final style in HttpSignatureStyle.values) {
      timed('changed on its way, as ${style.name}: refused', () async {
        final request = signedByAda(like(), style: style);
        final other = {...like(), 'object': 'https://two.example/other'};
        for (final changed in [
          HttpMessage(
            method: 'POST',
            uri: request.uri,
            headers: request.headers,
            body: utf8.encode(jsonEncode(other)),
          ),
          // The same signature, at another inbox.
          HttpMessage(
            method: 'POST',
            uri: two.server.addresses.inbox(bob),
            headers: request.headers,
            body: request.body,
          ),
        ]) {
          expect(await sendToTwo(changed), 401);
        }
        expect(two.heard, isEmpty);
      });
    }

    timed('signed for another server and passed on: refused', () async {
      final three = TestServer(network, 'three.example');
      final forThree = signedPost(
        three.server.addresses.sharedInbox,
        like(),
        keyId: one.server.addresses.rsaKey(ada),
        key: RsaKeyPair.fromPem(adaKeys.rsaPem),
      );
      final passedOn = HttpMessage(
        method: 'POST',
        uri: two.server.addresses.sharedInbox,
        headers: forThree.headers,
        body: forThree.body,
      );
      expect(await sendToTwo(passedOn), 401);
      expect(two.heard, isEmpty);
    });

    for (final (name, offset) in [
      ('two hours ago', const Duration(hours: -2)),
      ('in two hours', const Duration(hours: 2)),
    ]) {
      timed('signed $name: refused', () async {
        for (final style in HttpSignatureStyle.values) {
          expect(
            await sendToTwo(
              signedByAda(like(), style: style, at: now.add(offset)),
            ),
            401,
          );
        }
      });
    }

    timed('a signature leaving the body or path open: refused', () async {
      final request = signedByAda(like());
      final key = RsaKeyPair.fromPem(adaKeys.rsaPem);
      for (final names in [
        '(request-target) host date',
        'host date digest',
        '(request-target) date digest',
        '(request-target) host digest',
      ]) {
        final base = names
            .split(' ')
            .map(
              (name) => name == '(request-target)'
                  ? '$name: post /ap/inbox'
                  : '$name: ${request.headers[name]}',
            )
            .join('\n');
        final signature = base64.encode(key.sign(utf8.encode(base)));
        expect(
          await sendToTwo(
            request.withHeaders({
              'signature':
                  'keyId="${one.server.addresses.rsaKey(ada)}",'
                  'headers="$names",signature="$signature"',
            }),
          ),
          401,
          reason: names,
        );
      }
    });

    timed('an activity at another server than its sender: refused', () async {
      expect(
        await sendToTwo(signedByAda(like(id: 'https://three.example/1'))),
        400,
      );
    });

    timed('what is no activity: refused', () async {
      final inbox = two.server.addresses.sharedInbox;
      Future<int> status(String body, {String type = activityJson}) =>
          sendToTwo(
            HttpMessage(
              method: 'POST',
              uri: inbox,
              headers: {'content-type': type},
              body: utf8.encode(body),
            ),
          );

      expect(await status('{"type":'), 400);
      expect(await status('[]'), 400);
      expect(await status('{}'), 400);
      expect(await status('[' * 100000), 400);
      expect(await status('{}', type: 'text/html'), 415);
      expect(await status(' ' * (maxInboxBytes + 1)), 413);
      expect(
        await sendToTwo(
          HttpMessage(
            method: 'POST',
            uri: two.server.addresses.inbox('nobody'),
            headers: const {'content-type': activityJson},
          ),
        ),
        404,
      );
    });

    timed('passed on by another, its own proof holding: taken', () async {
      final activity = await withProof(
        {
          ...like(),
          '@context': const [activityStreamsContext, dataIntegrityContext],
        },
        verificationMethod: one.server.addresses.ed25519Key(ada),
        key: await Ed25519KeyPair.fromSeed(adaKeys.ed25519Seed),
        now: now,
      );
      final three = TestServer(network, 'three.example');
      final relay = await three.person('relay', bobKeys);
      HttpMessage passedOn(Map<String, Object?> activity) => signedPost(
        two.server.addresses.sharedInbox,
        activity,
        keyId: three.server.addresses.rsaKey(relay),
        key: RsaKeyPair.fromPem(bobKeys.rsaPem),
      );
      expect(
        await sendToTwo(
          passedOn({...activity, 'object': 'https://two.example/other'}),
        ),
        401,
      );
      expect(await sendToTwo(passedOn(activity)), 202);
      expect(two.heard.single.senderId, one.actor(ada));
    });

    timed('passed on again, wherever and however late: not taken', () async {
      final eve = await two.person('eve', adaKeys);
      final activity = await withProof(
        {
          ...like(),
          '@context': const [activityStreamsContext, dataIntegrityContext],
        },
        verificationMethod: one.server.addresses.ed25519Key(ada),
        key: await Ed25519KeyPair.fromSeed(adaKeys.ed25519Seed),
        now: now,
      );
      // By anybody at all, unsigned.
      Future<int> passOnTo(Uri inbox) => sendToTwo(
        HttpMessage(
          method: 'POST',
          uri: inbox,
          headers: const {'content-type': activityJson},
          body: utf8.encode(jsonEncode(activity)),
        ),
      );
      final inboxes = [
        two.server.addresses.sharedInbox,
        two.server.addresses.inbox(bob),
        two.server.addresses.inbox(eve),
      ];
      for (final inbox in inboxes) {
        expect(await passOnTo(inbox), 202);
      }
      expect(two.heard, hasLength(1));
      // By then it isn't remembered to have come.
      now = now.add(const Duration(days: 31));
      await two.server.prune('app');
      for (final inbox in inboxes) {
        expect(await passOnTo(inbox), 401);
      }
      expect(two.heard, hasLength(1));
      // Its sender itself may send it to each of them.
      expect(
        await sendToTwo(signedByAda(like(id: 'https://one.example/likes/2'))),
        202,
      );
    });

    timed('an actor somebody only claims to be is not kept', () async {
      final eve = one.actor('id-eve');
      await one.person('eve', bobKeys);
      final claimed = {
        ...like(id: 'https://one.example/likes/3'),
        'actor': '$eve',
      };
      HttpMessage signedWith(ActorKeys keys) => signedPost(
        two.server.addresses.sharedInbox,
        claimed,
        keyId: one.server.addresses.rsaKey('id-eve'),
        key: RsaKeyPair.fromPem(keys.rsaPem),
      );
      expect(await sendToTwo(signedWith(adaKeys)), 401);
      expect(await two.server.knownActor('app', eve), isNull);
      // Nor does the claim stand in the way of the one it is about.
      expect(await sendToTwo(signedWith(bobKeys)), 202);
      expect((await two.server.knownActor('app', eve))?.id, eve);
    });

    timed('an actor as long as a book is not taken', () async {
      final answer = network.hosts['one.example']!;
      network.hosts['one.example'] = (request) async {
        final given = await answer(request);
        return request.uri == one.actor(ada)
            ? HttpAnswer.json({
                ...jsonOf(given),
                'summary': 'a' * 200000,
              }, contentType: activityJson)
            : given;
      };
      expect(await sendToTwo(signedByAda(like())), 401);
      expect(await two.server.knownActor('app', one.actor(ada)), isNull);
    });

    timed('what others call it does not fill the log', () async {
      expect(
        await sendToTwo(
          HttpMessage(
            method: 'POST',
            uri: two.server.addresses.sharedInbox,
            headers: const {'content-type': activityJson},
            body: utf8.encode(
              jsonEncode({...like(), 'type': 'A\nLike ${'x' * 100000}'}),
            ),
          ),
        ),
        401,
      );
      expect(two.log.single.length, lessThan(1000));
      expect(two.log.single, isNot(contains('\n')));
    });

    timed(
      'an object by another is not taken at the word of its sender',
      () async {
        for (final (id, object) in [
          (1, note(two, 'forged', 'Never said')),
          (
            2,
            {
              'id': 'https://one.example/notes/1',
              'type': 'Note',
              'attributedTo': 'https://one.example/ap/actors/eve',
              'content': 'Never said',
            },
          ),
        ]) {
          await sendToTwo(
            signedByAda({
              ...like(id: 'https://one.example/creates/$id'),
              'type': 'Create',
              'object': object,
            }),
          );
          expect(two.heard.last.object, isNull);
          expect(two.heard.last.objectId, isNotNull);
        }
      },
    );

    timed('a key changed is read anew, but not at every try', () async {
      expect(await sendToTwo(signedByAda(like())), 202);
      final newKey = await RsaKeyPair.generate();
      final own = network.hosts['one.example']!;
      network.hosts['one.example'] = (request) async {
        final answer = await own(request);
        if (request.uri != one.actor(ada)) {
          return answer;
        }
        return HttpAnswer.json({
          ...jsonOf(answer),
          'publicKey': {
            'id': '${one.server.addresses.rsaKey(ada)}',
            'owner': '${one.actor(ada)}',
            'publicKeyPem': newKey.publicKey.toPem(),
          },
        }, contentType: activityJson);
      };
      HttpMessage signed() => signedPost(
        two.server.addresses.sharedInbox,
        like(id: 'https://one.example/likes/2'),
        keyId: one.server.addresses.rsaKey(ada),
        key: newKey,
      );
      final asked = network.sent.length;
      expect(await sendToTwo(signed()), 401);
      expect(network.sent, hasLength(asked + 1), reason: 'Asked just before.');
      now = now.add(const Duration(minutes: 6));
      expect(await sendToTwo(signed()), 202);
    });

    timed(
      'a sender who cannot be read is not asked for at every try',
      () async {
        network.hosts.remove('one.example');
        expect(await sendToTwo(signedByAda(like())), 401);
        final asked = network.sent.length;
        expect(await sendToTwo(signedByAda(like())), 401);
        expect(network.sent, hasLength(asked + 1));
      },
    );

    timed('one the host fails on is taken when it comes again', () async {
      two.failing = true;
      final request = signedByAda(like());
      await expectLater(network.send(request), throwsStateError);
      two.failing = false;
      expect(await sendToTwo(request), 202);
      expect(two.heard, hasLength(1));
    });
  });

  group('How much one server may send', () {
    setUp(() {
      two = TestServer(
        network,
        'two.example',
        senderLimit: const SenderLimit(burst: 3, perMinute: 1),
      );
    });

    Uri likeId(int i) => Uri.parse('https://one.example/likes/$i');

    Future<HttpAnswer> sendLike(int i) =>
        network.send(signedByAda(like(id: '${likeId(i)}')));

    /// A like by [name] of one.example, signed with a key that isn't theirs.
    HttpMessage claimed(String name, int i) => signedPost(
      two.server.addresses.sharedInbox,
      {...like(id: '${likeId(i)}'), 'actor': 'https://one.example/$name'},
      keyId: Uri.parse('https://one.example/$name#key'),
      key: RsaKeyPair.fromPem(bobKeys.rsaPem),
    );

    timed('beyond it, told when to come back, and taken then', () async {
      for (var i = 0; i < 3; i++) {
        expect((await sendLike(i)).status, 202);
      }
      for (var i = 0; i < 2; i++) {
        final refused = await sendLike(3);
        expect(refused.status, 429);
        expect(refused.headers['retry-after'], '61');
      }
      expect(two.heard, hasLength(3));
      expect(
        two.log.where((line) => line.contains('one.example')),
        hasLength(1),
        reason: 'Said once, not at every try.',
      );

      now = now.add(const Duration(seconds: 61));
      expect((await sendLike(3)).status, 202);
      expect((await sendLike(4)).status, 429);
      expect(two.heard, hasLength(4));
    });

    timed('another server has its own', () async {
      for (var i = 0; i < 4; i++) {
        await sendLike(i);
      }
      final three = TestServer(network, 'three.example');
      final eve = await three.person('eve', bobKeys);
      final request = signedPost(
        two.server.addresses.sharedInbox,
        {
          ...like(id: 'https://three.example/likes/1'),
          'actor': '${three.actor(eve)}',
        },
        keyId: three.server.addresses.rsaKey(eve),
        key: RsaKeyPair.fromPem(bobKeys.rsaPem),
      );
      expect(await sendToTwo(request), 202);
    });

    timed('what is sent by this package comes later, all of it', () async {
      final carl = await two.person('carl', bobKeys);
      await two.server.follow('app', carl, one.actor(ada));
      await settle([one, two]);
      for (var i = 0; i < 6; i++) {
        await post('note-$i');
      }
      await settle([one, two]);
      expect(two.heard.length, lessThan(6));
      for (var i = 0; i < 60 && two.heard.length < 6; i++) {
        now = now.add(const Duration(minutes: 5));
        await settle([one, two]);
      }
      expect(two.heard, hasLength(6));
    });

    timed('who only claims to be of a server uses up none of it', () async {
      expect((await sendLike(0)).status, 202);
      for (var i = 1; i < 20; i++) {
        expect(
          await sendToTwo(
            signedPost(
              two.server.addresses.sharedInbox,
              like(id: '${likeId(i)}'),
              keyId: one.server.addresses.rsaKey(ada),
              key: RsaKeyPair.fromPem(bobKeys.rsaPem),
            ),
          ),
          401,
        );
      }
      expect((await sendLike(1)).status, 202);
      expect((await sendLike(2)).status, 202);
    });

    timed('claims make it ask another server only so often', () async {
      expect((await sendLike(0)).status, 202);
      final asked = network.sent
          .where((request) => request.method == 'GET')
          .length;
      final answers = [
        for (var i = 1; i < 20; i++) await sendToTwo(claimed('nobody-$i', i)),
      ];
      expect(answers.toSet(), {401, 429});
      expect(
        network.sent.where((request) => request.method == 'GET').length - asked,
        lessThanOrEqualTo(3),
      );
      // Who is known is heard all the same, though due to be read again.
      now = now.add(const Duration(days: 8));
      for (var i = 20; i < 40; i++) {
        await sendToTwo(claimed('nobody-$i', i));
      }
      expect((await sendLike(1)).status, 202);
    });

    timed('what others pass on uses up none of what it sends', () async {
      final passedOn = [
        for (var i = 0; i < 5; i++)
          await withProof(
            like(id: '${likeId(100 + i)}'),
            key: await Ed25519KeyPair.fromSeed(adaKeys.ed25519Seed),
            verificationMethod: one.server.addresses.ed25519Key(ada),
            now: now,
          ),
      ];
      final answers = [
        for (final activity in passedOn)
          await sendToTwo(
            HttpMessage(
              method: 'POST',
              uri: two.server.addresses.sharedInbox,
              headers: const {'content-type': activityJson},
              body: utf8.encode(jsonEncode(activity)),
            ),
          ),
      ];
      expect(answers, [202, 202, 202, 429, 429]);
      expect((await sendLike(0)).status, 202);
    });

    timed('null is any amount', () async {
      two = TestServer(network, 'two.example', senderLimit: null);
      for (var i = 0; i < 30; i++) {
        expect((await sendLike(i)).status, 202);
      }
    });
  });

  group('Sending', () {
    timed('a server only knowing the newer signatures is reached', () async {
      await bobFollowsAda();
      final own = network.hosts['two.example']!;
      network.hosts['two.example'] = (request) async =>
          request.headers.containsKey('signature-input')
          ? await own(request)
          : HttpAnswer(401);
      await post('1');
      await settle([one]);
      expect(two.heard, hasLength(1));
      // Remembered: the next goes out right at once.
      final before = network.sent.length;
      await post('2');
      await settle([one]);
      expect(network.sent, hasLength(before + 1));
      expect(two.heard, hasLength(2));
    });

    timed('a server that is down is tried again, later each time', () async {
      await bobFollowsAda();
      final own = network.hosts.remove('two.example')!;
      await post('1');
      expect(await one.deliver(), 1);
      expect(await one.deliver(), 0);
      now = now.add(const Duration(minutes: 2));
      expect(await one.deliver(), 1);
      now = now.add(const Duration(minutes: 2));
      expect(await one.deliver(), 0);
      network.hosts['two.example'] = own;
      now = now.add(const Duration(minutes: 2));
      expect(await one.deliver(), 1);
      expect(two.heard, hasLength(1));
      expect(one.store.waiting, 0);
    });

    timed('and given up after ten attempts', () async {
      await bobFollowsAda();
      network.hosts['two.example'] = (_) async => HttpAnswer(503);
      await post('1');
      for (var i = 0; i < maxDeliveryAttempts; i++) {
        expect(await one.deliver(), 1);
        now = now.add(const Duration(hours: 15));
      }
      expect(one.store.waiting, 0);
      expect(one.log.single, contains('Given up'));
    });

    test('the waits grow from a minute to twelve hours', () {
      expect(deliveryDelay(0, 0), const Duration(minutes: 1));
      expect(deliveryDelay(2, 0), const Duration(minutes: 9));
      expect(deliveryDelay(50, 0), maxDeliveryDelay);
      expect(deliveryDelay(0, 1), const Duration(seconds: 72));
    });

    timed('what a server will never take is not sent again', () async {
      await bobFollowsAda();
      for (final status in [404, 410, 403]) {
        network.hosts['two.example'] = (_) async => HttpAnswer(status);
        await post('$status');
        await one.deliver();
        expect(one.store.waiting, 0, reason: '$status');
      }
    });

    timed('what is about one thing arrives in order', () async {
      await bobFollowsAda();
      final own = network.hosts['two.example']!;
      network.hosts['two.example'] = (_) async => HttpAnswer(503);
      await post('1');
      await one.deliver();
      await one.server.publish(
        'app',
        sender: ada,
        type: 'Update',
        object: note(one, '1', 'Hello again'),
        audience: const Audience.public(),
      );
      network.hosts['two.example'] = own;
      expect(await one.deliver(), 0, reason: 'The Create still waits.');
      now = now.add(const Duration(minutes: 2));
      await settle([one]);
      expect([for (final heard in two.heard) heard.type], ['Create', 'Update']);
    });

    timed('to some alone: they are sent it, nobody else reads it', () async {
      final activity = await post(
        'secret',
        audience: Audience.only({two.actor(bob)}),
      );
      await settle([one]);
      expect(two.heard.single.recipient, bob);
      expect(two.heard.single.activity.isPublic, isFalse);
      expect((await one.get(activity.path)).status, 404);
      expect(
        jsonOf(await one.get('/ap/actors/$ada/outbox')),
        containsPair('totalItems', 0),
      );
    });

    timed('nobody is told the numbers of who follows whom where the actor '
        'keeps them', () async {
      Future<Object?> told(String of) async => jsonOf(
        await one.get('/ap/actors/$ada/$of'),
      )['totalItems'];
      expect(await told('followers'), 0);
      expect(await told('following'), 0);
      one.people.actors[ada] = LocalActor(
        identifier: ada,
        username: 'ada',
        tellsCounts: false,
      );
      expect(await told('followers'), isNull);
      expect(await told('following'), isNull);
    });

    timed('the outbox shows what is public, the newest first', () async {
      for (var i = 0; i < 25; i++) {
        await post('$i');
      }
      final outbox = jsonOf(await one.get('/ap/actors/$ada/outbox'));
      expect(outbox['totalItems'], 25);
      final first = jsonOf(await one.get('/ap/actors/$ada/outbox?page=true'));
      expect(first['orderedItems'], hasLength(20));
      final next = Uri.parse(first['next']! as String);
      final second = jsonOf(await one.get('${next.path}?${next.query}'));
      expect(second['orderedItems'], hasLength(5));
      expect(second, isNot(contains('next')));
    });

    timed('something deleted before it left is only told deleted', () async {
      await bobFollowsAda();
      final activity = await post('1');
      await one.server.publish(
        'app',
        sender: ada,
        type: 'Delete',
        object: one.server.addresses.object('1'),
        audience: const Audience.public(),
      );
      await settle([one]);
      expect(two.heard.single.type, 'Delete');
      expect(two.heard.single.objectId, one.server.addresses.object('1'));
      expect((await one.get(activity.path)).status, 404);
    });

    timed('an object deleted says it is gone', () async {
      one.people.objects['1'] = note(one, '1', 'Hello');
      expect((await one.get('/ap/objects/1')).status, 200);
      one.people.objects['1'] = {
        'id': '${one.server.addresses.object('1')}',
        'type': 'Tombstone',
      };
      expect((await one.get('/ap/objects/1')).status, 410);
    });

    timed("only what is this server's own is created here", () async {
      await expectLater(
        one.server.publish(
          'app',
          sender: ada,
          type: 'Create',
          object: note(two, '1', 'Not mine'),
          audience: const Audience.public(),
        ),
        throwsArgumentError,
      );
    });
  });

  group('Going', () {
    timed('an actor deleted is gone everywhere', () async {
      await bobFollowsAda();
      final activity = await post('1');
      await settle([one, two]);
      await one.server.deleteActor('app', ada);
      await settle([one, two]);
      expect(two.heard.last.type, 'Delete');
      expect(await two.server.following('app', bob, one.actor(ada)), isNull);
      expect((await one.get('/ap/actors/$ada')).status, 410);
      expect((await one.get(activity.path)).status, 404);
      expect(
        (await one.get(
          '/.well-known/webfinger?resource=acct:ada@one.example',
        )).status,
        404,
      );
      await expectLater(post('2'), throwsStateError);
    });

    timed('one whose server says it is gone is believed, no other', () async {
      final delete = {
        ...like(id: 'https://one.example/deletes/1'),
        'type': 'Delete',
        'object': '${one.actor(ada)}',
      };
      final own = network.hosts['one.example']!;
      network.hosts['one.example'] = (_) async => HttpAnswer(404);
      expect(await sendToTwo(signedByAda(delete)), 401);
      now = now.add(const Duration(minutes: 6));
      network.hosts['one.example'] = (request) async =>
          request.uri == one.actor(ada) ? HttpAnswer(410) : await own(request);
      expect(await sendToTwo(signedByAda(like())), 401);
      expect(await sendToTwo(signedByAda(delete)), 202);
      expect(two.heard.single.sender, isNull);
      expect(two.heard.single.senderId, one.actor(ada));
    });
  });

  group('Blocking', () {
    timed('a server blocked is neither heard, told nor asked', () async {
      await bobFollowsAda();
      await post('waiting');
      await one.server.blockDomain('app', 'Two.example');
      expect(await one.server.blockedDomains('app'), ['two.example']);
      expect(await one.server.followers('app', ada), isEmpty);
      expect(one.store.waiting, 0);
      final asked = network.sent.length;

      final request = signedPost(
        one.server.addresses.sharedInbox,
        {
          'id': 'https://two.example/likes/1',
          'type': 'Like',
          'actor': '${two.actor(bob)}',
          'object': '${one.server.addresses.object('1')}',
        },
        keyId: two.server.addresses.rsaKey(bob),
        key: RsaKeyPair.fromPem(bobKeys.rsaPem),
      );
      expect((await network.send(request)).status, 403);
      expect(one.heard, isEmpty);
      await post('1', audience: Audience.only({two.actor(bob)}));
      expect(one.store.waiting, 0);
      await expectLater(
        one.server.fetch('app', two.actor(bob)),
        throwsA(isA<FetchException>()),
      );
      expect(network.sent, hasLength(asked + 1));

      await one.server.unblockDomain('app', 'two.example');
      expect((await network.send(request)).status, 202);
    });

    timed('who follows several here is listed once, with all of them, and '
        'known without asking', () async {
      await bobFollowsAda();
      final grace = await one.person('grace', bobKeys);
      await two.server.follow('app', bob, one.actor(grace));
      await two.deliver();
      final asked = network.sent.length;
      final found = await one.server.followersOfSome('app', {ada, grace});
      expect(found.single.actor.id, two.actor(bob));
      expect(found.single.follows, {ada, grace});
      expect(await one.server.followersOfSome('app', {'id-eve'}), isEmpty);
      expect(
        await one.server.followersOfSome('app', {ada}, after: two.actor(bob)),
        isEmpty,
      );
      expect(
        (await one.server.knownActor('app', two.actor(bob)))?.username,
        'bob',
      );
      expect(
        await one.server.knownActor('app', two.actor('id-nobody')),
        isNull,
      );
      expect(network.sent, hasLength(asked));
    });

    timed(
      'a report names what is here alone, and only a Flag is one',
      () async {
        Future<ReceivedActivity> sent(Map<String, Object?> json) async {
          one.heard.clear();
          final answer = await network.send(
            signedPost(
              one.server.addresses.sharedInbox,
              {
                'id': 'https://two.example/${json['type']}/${json.hashCode}',
                'actor': '${two.actor(bob)}',
                ...json,
              },
              keyId: two.server.addresses.rsaKey(bob),
              key: RsaKeyPair.fromPem(bobKeys.rsaPem),
            ),
          );
          expect(answer.status, 202);
          return one.heard.single;
        }

        final everything = [
          '${one.actor(ada)}',
          '${one.server.addresses.object('notes/1')}',
          'https://three.example/ap/actors/$ada',
          '${one.actor(ada)}/followers',
        ];
        final report = one.server.reportOf(
          await sent({
            'type': 'Flag',
            'object': everything,
            'content': ' <b>Spam</b> ',
          }),
        )!;
        expect(report.actors, {ada});
        expect(report.objects, {'notes/1'});
        expect(report.text, '<b>Spam</b>', reason: 'as it was said');
        final lemmys = one.server.reportOf(
          await sent({
            'type': 'Flag',
            'object': everything[1],
            'summary': 'Off topic',
          }),
        )!;
        expect(lemmys.actors, isEmpty);
        expect(lemmys.text, 'Off topic');
        expect(
          one.server.reportOf(
            await sent({'type': 'Flag', 'object': everything[2]}),
          ),
          isNull,
        );
        expect(
          one.server.reportOf(
            await sent({'type': 'Like', 'object': everything[1]}),
          ),
          isNull,
        );
      },
    );

    test('a block holds for every name below, and no other', () {
      Set<String> names(String host) =>
          blockableNames(Uri.parse('https://$host/x'));
      expect(names('a.two.example'), {
        'a.two.example',
        'two.example',
        'example',
      });
      expect(names('nottwo.example'), isNot(contains('two.example')));
    });
  });

  group('Asking others', () {
    void answer(String host, Map<String, HttpAnswer> answers) =>
        network.hosts[host] = (request) async =>
            answers[request.target] ?? HttpAnswer(404);

    HttpAnswer document(String id, {String type = activityJson}) =>
        HttpAnswer.json({'id': id, 'type': 'Note'}, contentType: type);

    Matcher refused(FetchFailure failure) => throwsA(
      isA<FetchException>().having((e) => e.failure, 'failure', failure),
    );

    Future<ApObject> fetch(String uri) =>
        one.server.fetch('app', Uri.parse(uri));

    timed('a document counts only at its own address', () async {
      answer('three.example', {
        '/ok': document('https://three.example/ok'),
        '/alias': document('https://three.example/ok'),
        '/forged': document('https://two.example/note'),
        '/loop': document('https://three.example/alias'),
        '/nameless': HttpAnswer.json(const {}, contentType: activityJson),
      });
      expect((await fetch('https://three.example/ok')).type, 'Note');
      expect(
        (await fetch('https://three.example/alias')).id,
        Uri.parse('https://three.example/ok'),
      );
      for (final path in ['forged', 'loop', 'nameless']) {
        await expectLater(
          fetch('https://three.example/$path'),
          refused(FetchFailure.refused),
          reason: path,
        );
      }
    });

    timed('a file somebody uploaded is no document', () async {
      answer('three.example', {
        for (final (i, type) in [
          'text/plain',
          'application/json',
          'application/ld+json',
        ].indexed)
          '/$i': document('https://three.example/$i', type: type),
        '/profile': document(
          'https://three.example/profile',
          type:
              'application/ld+json; '
              'profile="https://www.w3.org/ns/activitystreams"',
        ),
      });
      for (var i = 0; i < 3; i++) {
        await expectLater(
          fetch('https://three.example/$i'),
          refused(FetchFailure.refused),
        );
      }
      await fetch('https://three.example/profile');
    });

    timed('redirects are followed, but not to where it must not go', () async {
      HttpAnswer to(String location) =>
          HttpAnswer(302, headers: {'location': location});
      answer('three.example', {
        '/moved': to('/ok'),
        '/ok': document('https://three.example/ok'),
        '/round': to('/round'),
        '/home': to('https://one.example/ap/actors/$ada'),
        '/blocked': to('https://two.example/ap/actors/$bob'),
      });
      await one.server.blockDomain('app', 'two.example');
      expect(
        (await fetch('https://three.example/moved')).id,
        Uri.parse('https://three.example/ok'),
      );
      for (final path in ['round', 'home', 'blocked']) {
        await expectLater(
          fetch('https://three.example/$path'),
          refused(FetchFailure.refused),
          reason: path,
        );
      }
    });

    timed('an actor whose inbox is elsewhere is no usable one', () async {
      expect(
        RemoteActor.parse(const {
          'id': 'https://three.example/eve',
          'type': 'Person',
          'inbox': 'https://victim.example/inbox',
        }),
        isNull,
      );
      final actor = RemoteActor.parse(const {
        'id': 'https://three.example/eve',
        'type': 'Person',
        'inbox': 'https://three.example/inbox',
        'endpoints': {'sharedInbox': 'https://victim.example/inbox'},
      });
      expect(actor?.sharedInbox, isNull);
    });
  });

  timed('what is of no more use is forgotten', () async {
    await bobFollowsAda();
    await post('1', audience: Audience.only({two.actor(bob)}));
    await settle([one, two]);
    now = now.add(const Duration(days: 40));
    await two.server.prune('app');
    // Followed still, so known still.
    expect(await two.store.remoteActor('app', one.actor(ada)), isNotNull);
    await one.server.prune('app');
    expect(await one.server.followers('app', ada), hasLength(1));
  });
}
