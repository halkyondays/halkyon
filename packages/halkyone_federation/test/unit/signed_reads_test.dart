import 'package:clock/clock.dart';
import 'package:halkyone_federation/halkyone_federation.dart';
import 'package:halkyone_federation/testing.dart';
import 'package:test/test.dart';

import '../support/servers.dart';

void main() {
  late ActorKeys adaKeys;
  late ActorKeys bobKeys;
  setUpAll(() async => [adaKeys, bobKeys] = await [newKeys(), newKeys()].wait);

  // Both want what is asked of them signed.
  late TestNetwork network;
  late TestServer one;
  late TestServer two;
  late String ada;
  late String bob;
  late Uri post;

  setUp(() async {
    network = TestNetwork();
    one = TestServer(
      network,
      'one.example',
      requiresSignedReads: true,
      senderLimit: const SenderLimit(burst: 5, perMinute: 1),
    );
    two = TestServer(network, 'two.example', requiresSignedReads: true);
    ada = await one.person('ada', adaKeys);
    bob = await two.person('bob', bobKeys);
    await one.store.addIdentity('setup', instanceIdentifier, adaKeys);
    await two.store.addIdentity('setup', instanceIdentifier, bobKeys);
    one.people.objects['1'] = {
      'id': '${one.server.addresses.object('1')}',
      'type': 'Note',
    };
  });

  void timed(String name, Future<void> Function() body) => test(
    name,
    () => withClock(Clock.fixed(start), () async {
      post = await one.server.publish(
        'app',
        sender: ada,
        type: 'Create',
        object: one.people.objects['1']!,
        audience: const Audience.public(),
      );
      await body();
    }),
  );

  List<String> protected() => [
    '/ap/actors/$ada',
    '/ap/actors/$ada/outbox',
    '/ap/actors/$ada/outbox?page=true',
    '/ap/actors/$ada/followers',
    '/ap/actors/$ada/following',
    '/ap/objects/1',
    post.path,
  ];

  Future<HttpAnswer> read(
    String path, {
    Uri? keyId,
    ActorKeys? keys,
    String? signedPath,
    DateTime? at,
    HttpSignatureStyle style = HttpSignatureStyle.cavage,
  }) {
    final signed = signRequest(
      HttpMessage(
        method: 'GET',
        uri: Uri.parse('https://one.example${signedPath ?? path}'),
        headers: const {'accept': activityJson},
      ),
      style: style,
      keyId: keyId ?? two.server.addresses.rsaKey(instanceIdentifier),
      key: RsaKeyPair.fromPem((keys ?? bobKeys).rsaPem),
      now: at ?? clock.now(),
    );
    return network.send(
      HttpMessage(
        method: 'GET',
        uri: Uri.parse('https://one.example$path'),
        headers: signed.headers,
      ),
    );
  }

  timed('nothing is given to who does not sign', () async {
    for (final path in protected()) {
      final answer = await one.get(path);
      expect(answer.status, 401, reason: path);
      expect(answer.body, isEmpty, reason: path);
    }
    // Nor does what isn't there look any different.
    expect((await one.get('/ap/objects/none')).status, 401);
    expect((await one.get('/ap/actors/none')).status, 401);
  });

  timed('all of it is given to who does, for them alone', () async {
    for (final style in HttpSignatureStyle.values) {
      for (final path in protected()) {
        final answer = await read(path, style: style);
        expect(answer.status, 200, reason: '$path, ${style.name}');
        expect(answer.headers['cache-control'], contains('private'));
      }
    }
    expect((await read('/ap/objects/none')).status, 404);
  });

  timed('nothing to a server blocked, nor is it asked anything', () async {
    await one.server.blockDomain('app', 'two.example');
    for (final path in protected()) {
      expect((await read(path)).status, 403, reason: path);
    }
    expect(network.sent.where((it) => it.uri.host == 'two.example'), isEmpty);
  });

  timed('nothing for a signature that proves nothing', () async {
    final path = '/ap/actors/$ada';
    for (final (why, answer) in [
      ('of another key', await read(path, keys: adaKeys)),
      ('for something else', await read(path, signedPath: '/ap/objects/1')),
      (
        'too old',
        await read(path, at: start.subtract(const Duration(hours: 3))),
      ),
      (
        'by nobody',
        await read(path, keyId: Uri.parse('https://two.example/ap/x#key')),
      ),
      (
        'from nowhere',
        await read(path, keyId: Uri.parse('https://no.example/a#key')),
      ),
    ]) {
      expect(answer.status, 401, reason: why);
    }
    expect(
      (await read(path, keyId: one.server.addresses.rsaKey(ada))).status,
      403,
      reason: 'as this server itself',
    );
  });

  timed('claims make it ask another server only so often', () async {
    final answers = {
      for (var i = 0; i < 20; i++)
        (await read(
          '/ap/objects/1',
          keyId: Uri.parse('https://two.example/ap/actors/nobody-$i#key'),
        )).status,
    };
    expect(answers, {401, 429});
    expect(
      network.sent.where((it) => it.uri.host == 'two.example'),
      hasLength(lessThanOrEqualTo(5)),
    );
  });

  timed('a key with an address of its own is its owner’s', () async {
    // As GoToSocial has them.
    var asked = 0;
    final key = {
      'id': 'https://three.example/users/eve/main-key',
      'owner': 'https://three.example/users/eve',
      'publicKeyPem': RsaKeyPair.fromPem(bobKeys.rsaPem).publicKey.toPem(),
    };
    network.hosts['three.example'] = (request) async {
      asked++;
      return switch (request.uri.path) {
        '/users/eve/main-key' => HttpAnswer.json(
          key,
          contentType: activityJson,
        ),
        '/users/eve' => HttpAnswer.json({
          'id': 'https://three.example/users/eve',
          'type': 'Person',
          'inbox': 'https://three.example/users/eve/inbox',
          'publicKey': key,
        }, contentType: activityJson),
        '/stolen' => HttpAnswer.json({
          'id': 'https://three.example/stolen',
          'owner': '${two.actor(bob)}',
        }, contentType: activityJson),
        _ => HttpAnswer(404),
      };
    };
    final keyId = Uri.parse(key['id']!);
    for (var i = 0; i < 3; i++) {
      expect((await read('/ap/objects/1', keyId: keyId)).status, 200);
    }
    expect(asked, 2);
    expect(
      (await read(
        '/ap/objects/1',
        keyId: Uri.parse('https://three.example/stolen'),
      )).status,
      401,
    );
  });

  timed('what finding each other needs is there for all', () async {
    for (final path in [
      '/ap/actor',
      '/.well-known/webfinger?resource=acct:ada@one.example',
      '/.well-known/nodeinfo',
      '/nodeinfo/2.1',
    ]) {
      expect((await one.get(path)).status, 200, reason: path);
    }
  });

  timed('a browser is led to the page, and given no JSON', () async {
    final answer = await one.get(
      '/ap/actors/$ada',
      headers: const {'accept': 'text/html'},
    );
    expect(answer.status, 303);
    expect(answer.body, isEmpty);
    for (final path in protected().skip(1)) {
      final answer = await one.get(path, headers: {'accept': 'text/html'});
      expect(answer.status, 401, reason: path);
    }
  });

  timed('two servers that both want it follow and tell each other', () async {
    await two.server.follow('app', bob, one.actor(ada));
    await settle([one, two]);
    final follow = await two.server.following('app', bob, one.actor(ada));
    expect(follow?.isAccepted, isTrue);
    expect((await two.server.fetch('app', post)).type, 'Create');
  });
}
