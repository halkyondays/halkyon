import 'package:clock/clock.dart';
import 'package:halkyone_federation/halkyone_federation.dart';
import 'package:halkyone_federation/testing.dart';
import 'package:test/test.dart';

import '../support/servers.dart';

void main() {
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

  void timed(String name, Future<void> Function() body) =>
      test(name, () => withClock(Clock(() => now), body));

  Future<String> rsaKeyOf(String identifier) async =>
      (await one.store.identity('test', identifier))!.keys!.rsaPem;

  /// What [two] answers to a like signed with ada's first keys.
  Future<int> likeWithOldKey() async => (await network.send(
    signedPost(
      two.server.addresses.sharedInbox,
      {
        '@context': activityStreamsContext,
        'id': 'https://one.example/likes/1',
        'type': 'Like',
        'actor': '${one.actor(ada)}',
        'object': '${two.server.addresses.object('note')}',
      },
      keyId: one.server.addresses.rsaKey(ada),
      key: RsaKeyPair.fromPem(adaKeys.rsaPem),
    ),
  )).status;

  Future<void> bobFollowsAda() async {
    await two.server.follow('app', bob, one.actor(ada));
    await settle([one, two]);
  }

  timed('followers hear of new keys, and the old ones count no more', () async {
    await bobFollowsAda();
    expect(await likeWithOldKey(), 202, reason: 'The old key counts so far.');
    two.heard.clear();
    now = now.add(const Duration(minutes: 6));

    await one.server.replaceKeys('app', ada);
    await settle([one, two]);
    expect(two.heard.single.type, 'Update');
    expect(await likeWithOldKey(), 401);

    await one.server.publish(
      'app',
      sender: ada,
      type: 'Create',
      object: {
        'id': '${one.server.addresses.object('after')}',
        'type': 'Note',
        'content': 'Still here',
      },
      audience: const Audience.public(),
    );
    await settle([one, two]);
    expect(two.heard.last.type, 'Create');
    expect(await one.server.followers('app', ada), hasLength(1));
  });

  timed('followers who read the old keys just before hear later', () async {
    await bobFollowsAda();
    await one.server.replaceKeys('app', ada);
    await settle([one, two]);
    expect(two.heard, isEmpty);
    now = now.add(const Duration(minutes: 6));
    await settle([one, two]);
    expect(two.heard.single.type, 'Update');
  });

  timed("this server's own actor gets new keys too, telling nobody", () async {
    await one.server.replaceKeys('app', instanceIdentifier);
    expect(await rsaKeyOf(instanceIdentifier), isNot(adaKeys.rsaPem));
    expect(one.store.waiting, 0);
  });

  timed('an actor nobody may see gets new keys, telling nobody', () async {
    await bobFollowsAda();
    one.people.actors.remove(ada);
    await one.server.replaceKeys('app', ada);
    expect(await rsaKeyOf(ada), isNot(adaKeys.rsaPem));
    expect(one.store.waiting, 0);
  });

  timed('who has no keys is given none in their place', () async {
    await expectLater(one.server.replaceKeys('app', 'eve'), throwsStateError);
    await expectLater(
      one.server.replaceKeys('app', 'not/one'),
      throwsArgumentError,
    );
    expect(await one.store.identity('test', 'eve'), isNull);
  });

  timed('who is deleted gets no new keys', () async {
    await one.server.deleteActor('app', ada);
    await expectLater(one.server.replaceKeys('app', ada), throwsStateError);
    expect(await rsaKeyOf(ada), adaKeys.rsaPem);
  });

  timed('everyone with keys is listed, but for the deleted', () async {
    final eve = await one.person('eve', adaKeys);
    expect(await one.server.actorsWithKeys('app'), {
      ada,
      eve,
      instanceIdentifier,
    });
    await one.server.deleteActor('app', eve);
    expect(await one.server.actorsWithKeys('app'), {ada, instanceIdentifier});
  });
}
