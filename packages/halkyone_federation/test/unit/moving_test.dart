import 'package:clock/clock.dart';
import 'package:halkyone_federation/halkyone_federation.dart';
import 'package:halkyone_federation/testing.dart';
import 'package:test/test.dart';

import '../support/servers.dart';

void main() {
  late ActorKeys adaKeys;
  late ActorKeys bobKeys;
  setUpAll(() async => [adaKeys, bobKeys] = await [newKeys(), newKeys()].wait);

  // Ada moves from one to three; bob, on two, follows her.
  late TestNetwork network;
  late TestServer one;
  late TestServer two;
  late TestServer three;
  late String ada;
  late String bob;
  late DateTime now;

  setUp(() async {
    now = start;
    network = TestNetwork();
    one = TestServer(network, 'one.example');
    two = TestServer(network, 'two.example');
    three = TestServer(network, 'three.example');
    ada = await one.person('ada', adaKeys);
    bob = await two.person('bob', bobKeys);
    for (final (server, keys) in [
      (one, adaKeys),
      (two, bobKeys),
      (three, adaKeys),
    ]) {
      await server.store.addIdentity('setup', instanceIdentifier, keys);
    }
  });

  void timed(String name, Future<void> Function() body) =>
      test(name, () => withClock(Clock(() => now), body));

  Future<void> settleAll() => settle([one, two, three]);

  Future<bool?> follows(Uri actor) async =>
      (await two.server.following('app', bob, actor))?.isAccepted;

  Future<void> bobFollowsAda() async {
    await two.server.follow('app', bob, one.actor(ada));
    await settleAll();
    expect(await follows(one.actor(ada)), isTrue);
  }

  /// Ada at three, who says she is [aliases] too.
  Future<Uri> newAda(Set<Uri> aliases) async =>
      three.actor(await three.person('ada', adaKeys, alsoKnownAs: aliases));

  /// Has ada say, as whoever runs her server could, that she moved.
  HttpMessage claim(Uri to, {Uri? actor, Uri? object, int id = 1}) =>
      signedPost(
        two.server.addresses.sharedInbox,
        {
          '@context': activityStreamsContext,
          'id': 'https://one.example/moves/$id',
          'type': 'Move',
          'actor': '${actor ?? one.actor(ada)}',
          'object': '${object ?? one.actor(ada)}',
          'target': '$to',
        },
        keyId: one.server.addresses.rsaKey(ada),
        key: RsaKeyPair.fromPem(adaKeys.rsaPem),
      );

  timed('who followed follows where they moved to', () async {
    await bobFollowsAda();
    final to = await newAda({one.actor(ada)});
    await one.person('ada', adaKeys, movedTo: to);
    await one.server.updateActor('app', ada);
    await one.server.moveActor('app', ada, to);
    await settleAll();

    expect(await follows(to), isTrue);
    expect(await follows(one.actor(ada)), isNull);
    expect(await one.server.followers('app', ada), isEmpty);
    expect(await three.server.followers('app', ada), hasLength(1));
    expect(two.heard.map((it) => it.type), ['Update', 'Move']);
    final document = jsonOf(await one.get('/ap/actors/$ada'));
    expect(document['movedTo'], '$to');
    expect(
      jsonOf(await three.get('/ap/actors/$ada'))['alsoKnownAs'],
      ['${one.actor(ada)}'],
    );
    // Nobody follows the old address any more.
    await two.server.follow('app', bob, one.actor(ada));
    await settleAll();
    expect(await follows(one.actor(ada)), isNull);
  });

  timed('nobody is moved to somebody who knows nothing of it', () async {
    await bobFollowsAda();
    final to = await newAda({Uri.parse('https://one.example/other')});
    expect((await network.send(claim(to))).status, 202);
    await settleAll();
    expect(await follows(to), isNull);
    expect(await follows(one.actor(ada)), isTrue);
  });

  timed('nobody moves another, not even on their own server', () async {
    await bobFollowsAda();
    final eve = await one.person('eve', bobKeys);
    final to = await newAda({one.actor(ada), one.actor(eve)});
    final asEve = signedPost(
      two.server.addresses.sharedInbox,
      {
        'id': 'https://one.example/moves/1',
        'type': 'Move',
        'actor': '${one.actor(eve)}',
        'object': '${one.actor(ada)}',
        'target': '$to',
      },
      keyId: one.server.addresses.rsaKey(eve),
      key: RsaKeyPair.fromPem(bobKeys.rsaPem),
    );
    expect((await network.send(asEve)).status, 202);
    await settleAll();
    expect(await follows(to), isNull);
    expect(await follows(one.actor(ada)), isTrue);
  });

  timed('a move nobody here is concerned by asks nobody', () async {
    final to = await newAda({one.actor(ada)});
    expect((await network.send(claim(to))).status, 202);
    expect(
      network.sent.where((request) => request.uri.host == 'three.example'),
      isEmpty,
    );
  });

  timed('an alias added after it was last read counts', () async {
    await bobFollowsAda();
    final to = await newAda({});
    await two.server.remoteActor('app', to);
    await newAda({one.actor(ada)});
    expect((await network.send(claim(to))).status, 202);
    await settleAll();
    expect(await follows(to), isTrue);
  });

  timed('where it cannot be told for now, it is told again', () async {
    await bobFollowsAda();
    final to = await newAda({one.actor(ada)});
    final up = network.hosts.remove('three.example')!;
    expect((await network.send(claim(to))).status, 503);
    expect(await follows(one.actor(ada)), isTrue);
    network.hosts['three.example'] = up;
    now = now.add(const Duration(minutes: 6));
    expect((await network.send(claim(to))).status, 202);
    await settleAll();
    expect(await follows(to), isTrue);
  });

  timed('a move asks another server only as often as claims may', () async {
    two = TestServer(
      network,
      'two.example',
      senderLimit: const SenderLimit(burst: 5, perMinute: 1),
    );
    bob = await two.person('bob', bobKeys);
    await two.store.addIdentity('setup', instanceIdentifier, bobKeys);
    await bobFollowsAda();
    now = now.add(const Duration(minutes: 10));
    // Others claimed to be of three until no more is asked of it.
    for (var i = 0; i < 10; i++) {
      await network.send(
        signedPost(
          two.server.addresses.sharedInbox,
          {
            'id': 'https://three.example/likes/$i',
            'type': 'Like',
            'actor': 'https://three.example/nobody-$i',
          },
          keyId: Uri.parse('https://three.example/nobody-$i#key'),
          key: RsaKeyPair.fromPem(bobKeys.rsaPem),
        ),
      );
    }
    final asked = network.sent.length;
    final to = await newAda({one.actor(ada)});
    final answer = await network.send(claim(to));
    expect(answer.status, 429);
    expect(
      network.sent.skip(asked).where((it) => it.uri.host == 'three.example'),
      isEmpty,
    );
    now = now.add(const Duration(minutes: 2));
    expect((await network.send(claim(to))).status, 202);
  });

  timed('the host says who does not go along', () async {
    await bobFollowsAda();
    final to = await newAda({one.actor(ada)});
    two.people.unwantedMoves.add(to);
    await network.send(claim(to));
    await settleAll();
    expect(await follows(to), isNull);
    expect(await follows(one.actor(ada)), isNull);
  });

  timed('a move to a server blocked is not followed', () async {
    await bobFollowsAda();
    final to = await newAda({one.actor(ada)});
    await two.server.blockDomain('app', 'three.example');
    expect((await network.send(claim(to))).status, 202);
    await settleAll();
    expect(await follows(to), isNull);
    expect(await follows(one.actor(ada)), isTrue);
  });

  timed('a move here is told only where the actor here says so', () async {
    await bobFollowsAda();
    final asked = <Uri>[];
    two.people.onMove = asked.add;
    final here = two.actor(await two.person('ada', adaKeys));
    await network.send(claim(here));
    expect(asked, isEmpty);
    await two.person('ada', adaKeys, alsoKnownAs: {one.actor(ada)});
    await network.send(claim(here, id: 2));
    await settleAll();
    expect(asked, [here]);
    expect(await follows(one.actor(ada)), isNull);
  });

  timed('only a move both sides tell of is sent', () async {
    await bobFollowsAda();
    final to = await newAda({});
    await expectLater(
      one.server.moveActor('app', ada, to),
      throwsArgumentError,
      reason: 'Its own document does not say so.',
    );
    await one.person('ada', adaKeys, movedTo: to);
    await expectLater(one.server.moveActor('app', ada, to), throwsStateError);
    expect(one.store.waiting, 0);
    final nowhere = Uri.parse('https://three.example/ap/actors/nobody');
    await one.person('ada', adaKeys, movedTo: nowhere);
    await expectLater(
      one.server.moveActor('app', ada, nowhere),
      throwsA(isA<FetchException>()),
    );
  });
}
