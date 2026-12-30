import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';
import 'package:halkyone_federation/halkyone_federation.dart';
import 'package:halkyone_federation/testing.dart';
import 'package:halkyone_halkyon_distribution/halkyone_halkyon_distribution.dart';
import 'package:halkyone_halkyon_index/halkyone_halkyon_index.dart';
import 'package:test/test.dart';

import 'support/instance.dart';

void main() {
  late Directory folder;
  late TestNetwork network;
  late Instance other;
  late Ed25519KeyPair keys;
  late StudysetIndex index;
  late IndexServer server;
  late DateTime now;

  Future<void> start({
    int maxBytes = 1 << 30,
    int maxFetches = 16,
    int maxPerDomain = 20000,
    Duration patience = const Duration(seconds: 20),
    SenderLimit newPerDomain = const SenderLimit(),
  }) async {
    index = StudysetIndex(
      folder: folder,
      host: 'index.example',
      transport: network,
      maxBytes: maxBytes,
      maxFileBytes: 1000,
      maxFetches: maxFetches,
      maxPerDomain: maxPerDomain,
      patience: patience,
      newPerDomain: newPerDomain,
    );
    await index.load();
    server = IndexServer(index, keys);
  }

  setUpAll(() async {
    keys = await Ed25519KeyPair.fromSeed(
      Uint8List.fromList(List.filled(32, 7)),
    );
  });

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('index-');
    network = TestNetwork();
    other = Instance('other.example')..release(1);
    network.hosts['other.example'] = other.answer;
    now = DateTime.utc(2026, 12, 30, 12);
    await start();
  });
  tearDown(() => folder.delete(recursive: true));

  Future<HttpAnswer> get(String path, {String? language}) => withClock(
    Clock(() => now),
    () => server.handle(
      HttpMessage(
        method: 'GET',
        uri: Uri.parse('https://index.example$path'),
        headers: {'accept-language': ?language},
      ),
    ),
  );

  Future<int> status(String path) async => (await get(path)).status;

  const nihongo = '/studysets/v1/other.example/s/nihongo-ab23';
  const sum = '/sums/v1/other.example/s/nihongo-ab23';

  Future<List<String>> found([String query = '']) async {
    final json = jsonDecode(
      utf8.decode((await get('/search/v1?$query')).body),
    ) as Map<String, Object?>;
    return [
      for (final each in json['studysets']! as List<Object?>)
        (each! as Map<String, Object?>)['title']! as String,
    ];
  }

  Future<String> hashOf(int version) async =>
      ReleaseSum.read(utf8.decode((await get('$sum/$version')).body)).hash;

  Future<void> refresh() => withClock(Clock(() => now), index.refreshDue);

  group('A release', () {
    test('is had from the index as from its own instance', () async {
      other.release(2, files: ['a sound']);
      final file = sha256.convert(utf8.encode('a sound'));
      for (final path in ['', '/2', '/2/bundles/0', '/2/files/$file', '/1']) {
        final here = await get('$nihongo$path');
        final there = await other.answer(
          HttpMessage(
            method: 'GET',
            uri: Uri.parse('https://other.example$nihongo$path'),
          ),
        );
        expect(here.status, 200, reason: path);
        expect(here.body, there.body, reason: path);
      }
    });

    test('is fetched once, and had while its instance is away, after a '
        'restart too', () async {
      await get(nihongo);
      await get('$nihongo/1/bundles/0');
      final asked = [...other.asked];
      expect(asked, ['', '/1', '/1/bundles/0']);
      network.hosts.remove('other.example');
      now = now.add(const Duration(hours: 2));
      await start();
      for (final path in ['', '/1', '/1/bundles/0']) {
        expect(await status('$nihongo$path'), 200, reason: path);
      }
      expect(other.asked, asked);
      expect(await found(), ['Nihongo']);
    });

    test('is found a minute after it is out', () async {
      await get(nihongo);
      other.release(2, title: 'Nihongo again');
      expect(
        ReleaseListing.read(
          utf8.decode((await get(nihongo)).body),
        ).releases,
        hasLength(1),
      );
      now = now.add(const Duration(minutes: 1));
      expect(
        ReleaseListing.read(
          utf8.decode((await get(nihongo)).body),
        ).releases,
        hasLength(2),
      );
      expect(await found(), ['Nihongo again']);
    });

    test(
      'that holds something else later is refused, and the first is kept',
      () async {
        await get(nihongo);
        final first = await hashOf(1);
        expect(first, other.hashOf(1));
        other.release(1, card: 'another');
        expect(other.hashOf(1), isNot(first));
        now = now.add(const Duration(days: 2));
        expect(await hashOf(1), first);
        final had = ReleaseDocument.read(
          utf8.decode((await get('$nihongo/1')).body),
        );
        expect(had.hash, first);
        // With nothing of it kept either.
        await start(maxBytes: 1);
        await index.tidy();
        expect(await status('$nihongo/1'), 409);
        expect(await hashOf(1), first);
      },
    );

    test('whose files are others than it says is refused', () async {
      other
        ..release(1, files: ['a sound'])
        ..instead['/1/bundles/0'] = HttpAnswer(
          200,
          body: utf8.encode(bundleOf({'studyset.json': '{}'})),
        );
      final file = sha256.convert(utf8.encode('a sound'));
      other.instead['/1/files/$file'] = HttpAnswer(
        200,
        body: utf8.encode('a virus'),
      );
      expect(await status('$nihongo/1'), 200);
      expect(await status('$nihongo/1/bundles/0'), 409);
      expect(await status('$nihongo/1/files/$file'), 409);
      other.instead.clear();
      expect(await status('$nihongo/1/bundles/0'), 200);
      expect(await status('$nihongo/1/files/$file'), 200);
    });

    test('is not taken under a licence that allows no passing on, too large, '
        "or by somebody of another instance's", () async {
      other.release(1, license: 'Proprietary');
      expect(await status(nihongo), 404);
      now = now.add(const Duration(minutes: 2));
      other.release(1, files: ['x' * 1001]);
      expect(await status(nihongo), 404);
      now = now.add(const Duration(minutes: 2));
      other
        ..release(1)
        ..author = (address: 'ada@halkyon.example', name: 'Ada');
      expect(await status(nihongo), 404);
      expect(await found(), isEmpty);
      expect(await status('$sum/1'), 404);
    });

    test('is nowhere else', () async {
      for (final path in [
        '$nihongo/2',
        '$nihongo/0',
        '$nihongo/x',
        '$nihongo/1/bundles/1',
        '$nihongo/1/bundles/-1',
        '$nihongo/1/files/${'0' * 64}',
        '$nihongo/1/files/..%2f..%2fstudyset.json',
        '$nihongo/1/more',
        '$sum/2',
        '$sum/x',
        sum,
        '/studysets/v1/other.example/s/nothing-2345',
        '/studysets/v1/other.example/x/nihongo-ab23',
        '/studysets/v1/localhost/s/nihongo-ab23',
        '/studysets/v1/127.0.0.1/s/nihongo-ab23',
        '/studysets/v1/other.example%2f..%2f..%2fetc/s/nihongo-ab23',
        '/studysets/v1/other.example/s/..%2f..%2fnihongo',
        // Itself, which would ask itself again.
        '/studysets/v1/index.example/s/nihongo-ab23',
        '/studysets/v1',
        '/nothing',
      ]) {
        expect(await status(path), 404, reason: path);
      }
    });

    test('says why it is not had now', () async {
      network.hosts.remove('other.example');
      expect(await status(nihongo), 502);
      expect(await status('$sum/1'), 502);
    });
  });

  test('A studyset inside another leads to that one', () async {
    other.within = const StudysetAddress('other.example', 'japanese-x7k2');
    final listing = ReleaseListing.read(
      utf8.decode((await get(nihongo)).body),
    );
    expect('${listing.within}', 'other.example/s/japanese-x7k2');
    expect(await status(nihongo), 200);
    expect(other.asked, ['']);
    expect(await status('$nihongo/1'), 404);
    expect(await found(), isEmpty);
  });

  group('A studyset its author took back', () {
    test('is neither found nor listed, though its versions stay for who has '
        'them, and comes back', () async {
      await get('$nihongo/1/bundles/0');
      final hash = await hashOf(1);
      other.isPublic = false;
      now = now.add(const Duration(days: 2));
      await refresh();
      expect(await found(), isEmpty);
      expect(await status(nihongo), 404);
      expect(await status('$nihongo/1/bundles/0'), 200);
      expect(await hashOf(1), hash);
      other.isPublic = true;
      now = now.add(const Duration(days: 8));
      await refresh();
      expect(await found(), ['Nihongo']);
    });

    test('is still found while its instance is away, for a month', () async {
      await get(nihongo);
      network.hosts.remove('other.example');
      now = now.add(const Duration(days: 29));
      await refresh();
      expect(await found(), ['Nihongo']);
      now = now.add(const Duration(days: 2));
      await refresh();
      expect(await found(), isEmpty);
      expect(await status(nihongo), 200);
    });
  });

  group("A release's hash", () {
    test('is signed by the index, for what it is of alone', () async {
      final key = IndexKey.parse(utf8.decode((await get('/key')).body));
      network.hosts['index.example'] = server.handle;
      expect(await sumFrom(network, key, other.address, 1), other.hashOf(1));

      final said = ReleaseSum.read(utf8.decode((await get('$sum/1')).body));
      expect(await said.isSignedBy(key), isTrue);
      ReleaseSum changed({
        String? index,
        StudysetAddress? address,
        int? version,
        String? hash,
      }) => ReleaseSum(
        index: index ?? said.index,
        address: address ?? said.address,
        version: version ?? said.version,
        hash: hash ?? said.hash,
        signature: said.signature,
      );
      for (final other in [
        changed(index: 'else.example'),
        changed(address: const StudysetAddress('other.example', 'x-2345')),
        changed(version: 2),
        changed(hash: 'sha256:${'0' * 64}'),
      ]) {
        expect(await other.isSignedBy(key), isFalse);
        expect(
          await other.isSignedBy(IndexKey(other.index, key.multikey)),
          isFalse,
        );
      }
      // Another's key.
      final stranger = await Ed25519KeyPair.generate();
      await expectLater(
        sumFrom(
          network,
          IndexKey('index.example', stranger.multikey),
          other.address,
          1,
        ),
        throwsA(
          isA<SourceException>().having(
            (error) => error.failure,
            'failure',
            SourceFailure.unreadable,
          ),
        ),
      );
    });

    test('is known though nobody asked for the release before', () async {
      expect(await hashOf(1), other.hashOf(1));
      expect(other.asked, ['', '/1']);
    });
  });

  group('The search', () {
    setUp(() async {
      for (final (host, release) in [
        (
          'one.example',
          (Instance it) => it.release(1, title: 'Griechisch', front: 'el'),
        ),
        (
          'two.example',
          (Instance it) => it.release(
            1,
            title: 'Japanese',
            front: 'ja-JP',
            notes: 2,
            license: 'CC-BY-NC-ND-4.0',
            releasedAt: DateTime.utc(2099),
          ),
        ),
      ]) {
        final instance = Instance(host);
        release(instance);
        network.hosts[host] = instance.answer;
        now = now.add(const Duration(hours: 1));
        await get('/studysets/v1/${instance.address}');
      }
      now = now.add(const Duration(hours: 1));
      other.release(1, releasedAt: now);
      await get(nihongo);
    });

    test('has the newest release first, one said to be of 2099 when it was '
        'seen', () async {
      expect(await found(), ['Nihongo', 'Japanese', 'Griechisch']);
    });

    test('finds by title, author and address, every word of it', () async {
      expect(await found('q=JAPAN'), ['Japanese']);
      expect(await found('q=emi'), hasLength(3));
      expect(await found('q=emi+griech'), ['Griechisch']);
      expect(await found('q=two.example'), ['Japanese']);
      expect(await found('q=emi+nothing'), isEmpty);
    });

    test('finds by language, kind and licence', () async {
      expect(await found('front=ja'), ['Japanese']);
      expect(await found('front=j'), isEmpty);
      expect(await found('with=notes'), ['Japanese']);
      expect(await found('with=cards,pdfs'), isEmpty);
      expect(await found('license=cc-by-nc-nd-4.0'), ['Japanese']);
      expect(await found('adaptable=1'), ['Nihongo', 'Griechisch']);
      expect(await found('commercial=1'), ['Nihongo', 'Griechisch']);
      expect(await found('offset=2'), ['Griechisch']);
      expect(await found('offset=-1'), hasLength(3));
    });

    test('is a page that runs nothing, in German too', () async {
      final page = await get('/?q=japan', language: 'de-DE,de;q=0.9,en;q=0.5');
      final html = utf8.decode(page.body);
      expect(html, contains('<html lang="de">'));
      expect(html, contains('1 Lernset<'));
      expect(html, contains('href="https://two.example/s/nihongo-ab23"'));
      expect(html, contains('${server.key}'));
      expect(html, isNot(contains('<script')));
      expect(
        page.headers['content-security-policy'],
        startsWith("default-src 'none'"),
      );
    });

    test("shows what strangers write as text, and one's own search", () async {
      const title = '<script>alert(1)</script>"&';
      other
        ..release(2, title: title)
        ..author = (address: 'emi@other.example', name: '<b>Emi');
      now = now.add(const Duration(minutes: 2));
      await get(nihongo);
      final html = utf8.decode(
        (await get('/?q=${Uri.encodeQueryComponent('"><script>')}')).body,
      );
      expect(html, isNot(contains('<script>')));
      expect(html, contains('value="&quot;&gt;&lt;script&gt;"'));
      final all = utf8.decode((await get('/')).body);
      expect(all, isNot(contains('<script>')));
      expect(all, isNot(contains('<b>')));
      expect(all, contains('&lt;script&gt;alert(1)'));
    });
  });

  group('An operator', () {
    test('takes a studyset or a whole domain out, and what is kept of it goes '
        'but for its hash', () async {
      other.release(1, files: ['a sound']);
      final file = sha256.convert(utf8.encode('a sound'));
      await get('$nihongo/1/files/$file');
      for (final what in [
        'https://other.example/s/nihongo-ab23',
        'Other.example',
        'example',
      ]) {
        final line = BlockList.lineOf(what) ?? what;
        // As its command does, beside the running index.
        final list = BlockList(File('${folder.path}/blocked.txt'));
        await list.change(line, isBlocked: true);
        for (final path in [
          nihongo,
          '$nihongo/1',
          '$nihongo/1/bundles/0',
          '$nihongo/1/files/$file',
          '$sum/1',
        ]) {
          expect(await status(path), 451, reason: '$what $path');
        }
        expect(await found(), isEmpty, reason: what);
        await list.change(line, isBlocked: false);
        expect(list.lines, isEmpty);
      }
      final list = BlockList(File('${folder.path}/blocked.txt'));
      await list.change('other.example', isBlocked: true);
      await index.forgetBlocked();
      final left = [
        for (final each in folder.listSync(recursive: true))
          if (each is File && !each.path.endsWith('blocked.txt')) each,
      ];
      expect(left, hasLength(1));
      final text = left.single.readAsStringSync();
      expect(text, isNot(contains('Emi')));
      expect(text, isNot(contains('Nihongo')));
      expect(text, contains(other.hashOf(1)));
      // Let in again, it is as it was, or refused.
      await list.change('other.example', isBlocked: false);
      now = now.add(const Duration(minutes: 2));
      expect(await status(nihongo), 200);
      expect(await found(), ['Nihongo']);
      expect(await status('$nihongo/1/files/$file'), 200);
    });

    test('is told what is neither a domain nor an address', () {
      expect(BlockList.lineOf('other.example'), 'other.example');
      expect(
        BlockList.lineOf('https://Other.example/s/x-2345/'),
        'other.example/s/x-2345',
      );
      for (final text in ['', 'example/x', 'a b.example', '../x']) {
        expect(BlockList.lineOf(text), isNull, reason: text);
      }
    });
  });

  group('It takes no more than it can', () {
    test('of one domain, whatever the names below it', () async {
      await start(newPerDomain: const SenderLimit(burst: 2, perMinute: 1));
      for (final (i, wanted) in [404, 404, 429].indexed) {
        network.hosts['a$i.evil.example'] = (_) async => HttpAnswer(404);
        expect(
          await status('/studysets/v1/a$i.evil.example/s/x-2345'),
          wanted,
        );
      }
      // Below co.uk everybody has their own.
      for (final host in ['one.co.uk', 'two.co.uk', 'three.co.uk']) {
        network.hosts[host] = (_) async => HttpAnswer(404);
        expect(await status('/studysets/v1/$host/s/x-2345'), 404);
      }
      final refused = await get('/studysets/v1/a9.evil.example/s/x-2345');
      expect(int.parse(refused.headers['retry-after']!), greaterThan(10));
      network.hosts['nice.test'] = Instance('nice.test').answer;
      expect(await status('/studysets/v1/nice.test/s/x-2345'), 404);
    });

    test('at once', () async {
      await start(maxFetches: 0);
      expect(await status(nihongo), 503);
    });

    test('of one domain at once, however slow it is', () async {
      final hanging = Completer<HttpAnswer>();
      final waiting = <Future<int>>[];
      for (var i = 0; i < 6; i++) {
        network.hosts['a$i.evil.example'] = (_) => hanging.future;
        waiting.add(status('/studysets/v1/a$i.evil.example/s/x-2345'));
      }
      expect(await waiting[4], 503);
      expect(await waiting[5], 503);
      expect(await status(nihongo), 200);
      hanging.complete(HttpAnswer(404));
      expect(await Future.wait(waiting.take(4)), everyElement(404));
    });

    test('and waits for no list for long', () async {
      await start(patience: const Duration(milliseconds: 50));
      network.hosts['slow.example'] = (_) => Completer<HttpAnswer>().future;
      expect(
        await status('/studysets/v1/slow.example/s/x-2345'),
        greaterThanOrEqualTo(500),
      );
    });

    test('of one domain in all, those it has aside', () async {
      await start(maxPerDomain: 1);
      expect(await status(nihongo), 200);
      final more = Instance('more.other.example')..release(1);
      network.hosts['more.other.example'] = more.answer;
      const moreAt = '/studysets/v1/more.other.example/s/nihongo-ab23';
      expect(await status(moreAt), 429);
      expect(await status(nihongo), 200);
      // Also those it had before it was started.
      await start(maxPerDomain: 1);
      expect(await status(moreAt), 429);
      await start();
      expect(await status(moreAt), 200);
    });

    test('what leads nowhere is not asked for again at once', () async {
      other.isPublic = false;
      await status(nihongo);
      await status(nihongo);
      expect(network.sent, hasLength(1));
      other.isPublic = true;
      now = now.add(const Duration(minutes: 1));
      expect(await status(nihongo), 200);
    });

    test('on its disk: what can be fetched again goes first, and is', () async {
      final gone = Instance('gone.example')
        ..release(1, title: 'Gone', files: ['y' * 900]);
      network.hosts['gone.example'] = gone.answer;
      other.release(1, files: ['x' * 900]);
      final x = sha256.convert(utf8.encode('x' * 900));
      final y = sha256.convert(utf8.encode('y' * 900));
      const goneAt = '/studysets/v1/gone.example/s/nihongo-ab23';
      expect(await status('$goneAt/1/files/$y'), 200);
      expect(await status('$nihongo/1/files/$x'), 200);
      gone.isPublic = false;
      now = now.add(const Duration(days: 2));
      await refresh();
      final bytes = [
        for (final each in folder.listSync(recursive: true))
          if (each is File) each.lengthSync(),
      ].fold(0, (sum, size) => sum + size);
      await start(maxBytes: bytes - 1);
      await index.tidy();
      expect(await status('$goneAt/1/files/$y'), 200);
      final asked = other.asked.length;
      expect(await status('$nihongo/1/files/$x'), 200);
      expect(other.asked.length, greaterThan(asked));
    });
  });

  test('Nothing is written by asking otherwise', () async {
    for (final method in ['POST', 'PUT', 'DELETE']) {
      final answer = await server.handle(
        HttpMessage(
          method: method,
          uri: Uri.parse('https://index.example$nihongo'),
        ),
      );
      expect(answer.status, 405);
    }
    expect(network.sent, isEmpty);
  });

  test('Over HTTP it answers as itself, a file never to be shown', () async {
    other.release(1, files: ['a sound']);
    final file = sha256.convert(utf8.encode('a sound'));
    final http = await server.serve(0);
    final client = HttpClient();
    addTearDown(() async {
      client.close(force: true);
      await http.close(force: true);
    });
    Future<HttpClientResponse> ask(String method, String path) async =>
        await (await client.openUrl(
          method,
          Uri.parse('http://localhost:${http.port}$path'),
        )).close();
    final got = await ask('GET', '$nihongo/1/files/$file');
    expect(got.statusCode, 200);
    expect(got.headers.value('content-disposition'), 'attachment');
    expect(got.headers.value('x-content-type-options'), 'nosniff');
    expect(await utf8.decodeStream(got), 'a sound');
    final head = await ask('HEAD', '/');
    expect(head.statusCode, 200);
    expect(await head.toList(), isEmpty);
    expect((await ask('GET', '/nothing')).statusCode, 404);
    expect((await ask('GET', '/healthz')).statusCode, 200);
  });

  group('The settings', () {
    final good = {'INDEX_DOMAIN': 'index.example', 'INDEX_KEY': '0a' * 32};

    test('are a domain and a key, the rest having a default', () {
      final settings = IndexSettings.from({...good, 'INDEX_MAX_GB': '2'});
      expect(settings.host, 'index.example');
      expect(settings.seed, List.filled(32, 10));
      expect(settings.maxBytes, 2 * 1024 * 1024 * 1024);
      expect((settings.folder, settings.port), ('/data', 8080));
    });

    test('stop it where they are wrong, without saying the key', () {
      for (final wrong in [
        {'INDEX_DOMAIN': ''},
        {'INDEX_DOMAIN': 'https://index.example'},
        {'INDEX_KEY': ''},
        {'INDEX_KEY': 'secret'},
        {'INDEX_MAX_GB': '0'},
        {'INDEX_PORT': 'x'},
      ]) {
        expect(
          () => IndexSettings.from({...good, ...wrong}),
          throwsA(
            isA<FormatException>().having(
              (error) => error.message,
              'message',
              isNot(contains('secret')),
            ),
          ),
          reason: '$wrong',
        );
      }
    });
  });
}
