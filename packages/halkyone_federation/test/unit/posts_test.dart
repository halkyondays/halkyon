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

  setUp(() async {
    network = TestNetwork();
    one = TestServer(network, 'one.example');
    two = TestServer(network, 'two.example');
    ada = await one.person('ada', adaKeys);
    bob = await two.person('bob', bobKeys);
    await one.store.addIdentity('setup', instanceIdentifier, adaKeys);
    await two.store.addIdentity('setup', instanceIdentifier, bobKeys);
  });

  void timed(String name, Future<void> Function() body) =>
      test(name, () => withClock(Clock.fixed(start), body));

  Future<NoteText> compose(String text, {bool withTags = true}) =>
      one.server.posts.compose(
        'app',
        text,
        hashtagPage: withTags
            ? (tag) => Uri.parse('https://one.example/tags/').resolve(
                Uri.encodeComponent(tag),
              )
            : null,
      );

  const bobLink =
      '<span class="h-card"><a href="https://two.example/@bob" '
      'class="u-url mention">@<span>bob</span></a></span>';

  String link(String address) =>
      '<a href="$address" target="_blank" '
      'rel="nofollow noopener noreferrer">$address</a>';

  group('What somebody typed', () {
    for (final (typed, html) in [
      ('Hello', '<p>Hello</p>'),
      ('', ''),
      (' \n ', ''),
      ('a\r\nb\n\n\nc', '<p>a<br>b</p><p>c</p>'),
      (
        '<script>alert("1")</script> & co',
        '<p>&lt;script&gt;alert(&quot;1&quot;)&lt;&#47;script&gt; &amp; co</p>',
      ),
      ('mail ada@two.example', '<p>mail ada@two.example</p>'),
      ('@nobody and @nobody@two.example', null),
      ('@eve@unreachable.example', null),
      ('#1 is a number', null),
      ('a#b &#39; https:// @ #', '<p>a#b &amp;#39; https:&#47;&#47; @ #</p>'),
    ]) {
      timed(typed, () async {
        final text = await compose(typed);
        expect(text.html, html ?? '<p>$typed</p>');
        expect(text.mentions, isEmpty);
        expect(text.hashtags, isEmpty);
      });
    }

    timed('web addresses are links, without what ends the sentence', () async {
      for (final (typed, address, rest) in [
        ('https://a.example/b.', 'https://a.example/b', '.'),
        ('https://a.example/b_(c)', 'https://a.example/b_(c)', ''),
        ('https://a.example/b)', 'https://a.example/b', ')'),
        ('https://a.example/@bob@two.example', null, ''),
      ]) {
        final text = await compose(typed);
        final shown = (address ?? typed).replaceAll('/', '&#47;');
        expect(text.html, '<p>${link(shown)}$rest</p>');
        expect(text.mentions, isEmpty);
      }
      final quoted = await compose('https://a.example/"onclick="x');
      expect(quoted.html, contains('&quot;onclick=&quot;x'));
    });

    timed('who is named is looked up once, here and elsewhere', () async {
      final text = await compose(
        'Hi @bob@two.example, @BOB@Two.example and @Ada!',
      );
      expect(
        text.html.replaceAll('&#47;', '/'),
        '<p>Hi $bobLink, $bobLink and <span class="h-card">'
        '<a href="https://one.example/@ada" class="u-url mention">@'
        '<span>ada</span></a></span>!</p>',
      );
      expect(
        {for (final it in text.mentions) it.name.toLowerCase(): it.actor},
        {
          '@bob@two.example': two.actor(bob),
          '@ada@one.example': one.actor(ada),
        },
      );
    });

    timed('hashtags are links where they have a page', () async {
      final text = await compose('#Müsli #日本 #2026 #a_1');
      expect(text.hashtags.keys, ['Müsli', '日本', 'a_1']);
      expect(text.html, contains('#<span>Müsli</span></a>'));
      expect(text.html, contains(' #2026 '));
      final without = await compose('#Tag', withTags: false);
      expect(without.html, '<p>#Tag</p>');
      expect(without.hashtags, isEmpty);
    });

    timed('naming many makes it ask only for so many', () async {
      await compose(
        [for (var i = 0; i < 100; i++) '@a$i@two.example'].join(' '),
      );
      expect(network.sent.length, lessThanOrEqualTo(20));
    });

    timed('no text takes long', () async {
      for (final piece in [
        '@', '@a', '@a@', '#', '#a', 'https://', 'https://a.b/)', ')', '\n', //
        'a.', '@a-.', '(',
      ]) {
        for (final text in [
          piece * (50000 ~/ piece.length),
          'https://a.example/${piece * (50000 ~/ piece.length)}',
        ]) {
          final watch = Stopwatch()..start();
          await compose(text);
          expect(watch.elapsedMilliseconds, lessThan(3000), reason: piece);
        }
      }
    });
  });

  group('Posts', () {
    Note reply({DateTime? editedAt, String html = '<p>Hello</p>'}) => Note(
      id: '1',
      text: NoteText(
        html: html,
        mentions: [Mention(actor: two.actor(bob), name: '@bob@two.example')],
        hashtags: {'Tag': Uri.parse('https://one.example/tags/tag')},
      ),
      publishedAt: start,
      editedAt: editedAt,
      inReplyTo: (
        object: Uri.parse('https://two.example/ap/objects/9'),
        author: two.actor(bob),
      ),
      warning: 'Spoiler <3',
      attachments: [
        Attachment(
          url: Uri.parse('https://one.example/cat.webp'),
          mediaType: 'image/webp',
          description: 'A cat',
        ),
      ],
      language: 'en',
    );
    const audience = Audience.public();

    timed('come as they were sent, to whom they name', () async {
      await one.server.posts.post(
        'app',
        sender: ada,
        note: reply(),
        audience: audience,
      );
      await settle([one, two]);
      final heard = two.heard.single;
      final note = heard.object!;
      expect(heard.type, 'Create');
      expect(note.type, 'Note');
      expect(note.isPublic, isTrue);
      expect(note.html('content'), '<p>Hello</p>');
      expect(note.text('summary'), 'Spoiler &lt;3');
      expect(note.json['sensitive'], isTrue);
      expect(note.time('published'), start);
      expect(note.time('updated'), isNull);
      expect(note.uri('inReplyTo')?.path, '/ap/objects/9');
      expect(note.mentions, [two.actor(bob)]);
      expect(note.hashtags, ['Tag']);
      expect(note.objects('attachment').single.text('name'), 'A cat');
      expect(two.server.posts.addressedHere(note), {bob});
      expect(one.server.posts.addressedHere(note), isEmpty);

      // At its own address it reads the same.
      one.people.objects['1'] = one.server.posts.documentOf(
        reply(),
        sender: ada,
        audience: audience,
      );
      final fetched = await two.server.fetch('app', note.id!);
      expect({...fetched.json}..remove('@context'), note.json);
    });

    timed('to some alone, neither is public', () async {
      final activity = await one.server.posts.post(
        'app',
        sender: ada,
        note: reply(),
        audience: Audience.only({two.actor(bob)}),
      );
      await settle([one, two]);
      expect(two.heard.single.object!.isPublic, isFalse);
      expect((await one.get(activity.path)).status, 404);
    });

    timed('changed and deleted, in order', () async {
      final posts = one.server.posts;
      await posts.post('app', sender: ada, note: reply(), audience: audience);
      await settle([one, two]);
      await posts.edit(
        'app',
        sender: ada,
        note: reply(
          editedAt: start.add(const Duration(hours: 1)),
          html: '<p>Bye</p>',
        ),
        audience: audience,
      );
      await settle([one, two]);
      await posts.delete(
        'app',
        sender: ada,
        id: '1',
        audience: Audience.public(actors: {two.actor(bob)}),
      );
      await settle([one, two]);
      expect(two.heard.map((it) => it.type), ['Create', 'Update', 'Delete']);
      expect(two.heard[1].object!.html('content'), '<p>Bye</p>');
      expect(two.heard[1].object!.time('updated')?.hour, start.hour + 1);
      expect(two.heard[2].objectId, one.server.addresses.object('1'));
      expect(
        () => posts.edit('app', sender: ada, note: reply(), audience: audience),
        throwsArgumentError,
      );
    });

    timed(
      'in a group reach who follows the group, as they were sent',
      () async {
        final group = await one.person('trees', bobKeys);
        await two.server.follow('app', bob, one.actor(group));
        await settle([one, two]);
        final posts = one.server.posts;
        final page = Note(
          id: '1',
          type: NoteType.page,
          title: 'Which <oak> is this?',
          group: one.actor(group),
          publishedAt: start,
          text: const NoteText(html: '<p>It is tall.</p>'),
        );
        final created = await posts.post(
          'app',
          sender: ada,
          note: page,
          audience: const Audience.public(),
        );
        // Nobody follows its writer: only the group's followers hear of it.
        await settle([one, two]);
        expect(two.heard, isEmpty);

        final activity = (await one.server.activityAt('app', created))!;
        await posts.passOn('app', sender: group, activity: activity);
        await settle([one, two]);
        final heard = two.heard.single;
        expect(heard.type, 'Announce');
        expect(heard.senderId, one.actor(group));
        final inner = heard.activity.objects('object').single;
        expect(inner.json, activity);
        final object = inner.objects('object').single;
        expect(object.type, 'Page');
        expect(object.text('name'), 'Which <oak> is this?');
        expect(object.uri('audience'), one.actor(group));
        expect(object.uris('cc'), contains(one.actor(group)));
        expect(one.server.posts.addressedHere(object), {group});
        // Nor does the group show for good what its writer may delete.
        final shown = jsonOf(
          await one.get('/ap/actors/$group/outbox?page=true'),
        );
        expect(shown['orderedItems'], isEmpty);
        final path = heard.activity.id!.path;
        expect((await one.get(path)).status, 404);

        // So does what becomes of it, from its writer.
        two.heard.clear();
        await posts.delete(
          'app',
          sender: ada,
          id: '1',
          audience: Audience.public(followersOf: {group}),
        );
        await settle([one, two]);
        expect(two.heard.single.type, 'Delete');
        expect(two.heard.single.senderId, one.actor(ada));
        expect(
          two.heard.single.activity.json['cc'],
          ['${one.server.addresses.followers(ada)}'],
        );
        await one.server.deleteActor('app', ada, followersOf: {group});
        await settle([one, two]);
        expect(two.heard.last.objectId, one.actor(ada));
      },
    );

    timed('to some alone are given to nobody to pass on', () async {
      final activity = await one.server.posts.post(
        'app',
        sender: ada,
        note: reply(),
        audience: Audience.only({two.actor(bob)}),
      );
      expect(await one.server.activityAt('app', activity), isNull);
      expect(
        await one.server.activityAt('app', two.server.addresses.object('1')),
        isNull,
      );
    });

    timed('likes and boosts, and taking them back', () async {
      final posts = one.server.posts;
      final object = Uri.parse('https://two.example/ap/objects/9');
      final author = two.actor(bob);
      final like = await posts.like(
        'app',
        sender: ada,
        object: object,
        author: author,
      );
      final boost = await posts.boost(
        'app',
        sender: ada,
        object: object,
        author: author,
      );
      await settle([one, two]);
      expect((await one.get(like.path)).status, 404);
      expect((await one.get(boost.path)).status, 200);
      await posts.unlike(
        'app',
        sender: ada,
        activity: like,
        object: object,
        author: author,
      );
      await posts.unboost(
        'app',
        sender: ada,
        activity: boost,
        object: object,
        author: author,
      );
      await settle([one, two]);
      expect(two.heard.map((it) => it.type), [
        'Like',
        'Announce',
        'Undo',
        'Undo',
      ]);
      expect(
        [for (final it in two.heard.skip(2)) it.object!.id],
        [
          like,
          boost,
        ],
      );
      expect(two.heard[2].object!.uri('object'), object);
      expect((await one.get(boost.path)).status, 404);
    });
  });
}
