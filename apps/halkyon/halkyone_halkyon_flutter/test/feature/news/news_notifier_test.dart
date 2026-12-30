import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/profile/public_person.dart';
import 'package:halkyone_halkyon_core/feature/feedback/model/feedback.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations_en.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/model/discussion.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/model/feed.dart';
import 'package:halkyone_halkyon_flutter/src/feature/news/data/local_notifications.dart';
import 'package:halkyone_halkyon_flutter/src/feature/news/data/news_notifier.dart';
import 'package:halkyone_halkyon_flutter/src/feature/news/data/news_reader.dart';
import 'package:halkyone_halkyon_flutter/src/feature/news/data/news_switch.dart';
import 'package:halkyone_halkyon_flutter/src/feature/news/model/news.dart';

import '../../support/fake_news.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MemoryDocumentShelf shelf;
  late FakeSystemNotifications system;
  late FakeNewsGateway gateway;
  late NewsSwitch news;
  late List<DiscussionSummary> discussions;
  late List<FeedbackThread> threads;
  late bool isSignedOut;

  setUp(() async {
    isSignedOut = false;
    shelf = MemoryDocumentShelf();
    system = FakeSystemNotifications();
    gateway = FakeNewsGateway();
    discussions = [];
    threads = [];
    news = await NewsSwitch.open(shelf.document('switch.json'), system: system);
  });
  tearDown(() => news.dispose());

  final reader = NewsReader(
    discussions: () async => discussions,
    feedback: () async => threads,
    posts: () => gateway.posts(),
  );

  /// The app opened, as one of the person's.
  Future<NewsNotifier> opened() async {
    final notifier = NewsNotifier(
      news,
      person: 'ada',
      gateway: gateway,
      reader: reader,
      texts: () async => AppLocalizationsEn(),
      told: shelf.document('told.json'),
      isSignedOut: () => isSignedOut,
    )..start();
    addTearDown(notifier.dispose);
    await notifier.check();
    return notifier;
  }

  DiscussionSummary discussion(
    String id, {
    int active = 1,
    bool unseen = true,
    bool mine = true,
  }) => DiscussionSummary(
    questionId: id,
    publicId: 'pub-1',
    studysetTitle: 'Japanese',
    title: 'Question $id',
    asker: null,
    askerIsAuthor: false,
    target: const DiscussionTarget(
      kind: DiscussionTargetKind.studyset,
      item: 'root',
      version: 1,
    ),
    createdAt: DateTime.utc(2026, 12, 30),
    // Whatever happens in it counts here, also what isn't news.
    activeAt: DateTime.utc(2026, 12, 31),
    newsAt: DateTime.utc(2026, 12, 30, active),
    answers: 0,
    accepted: false,
    mine: mine,
    unseen: unseen,
  );

  FeedbackThread thread({
    FeedbackKind kind = FeedbackKind.report,
    FeedbackStatus status = FeedbackStatus.open,
    bool mine = false,
    List<FeedbackMessage> messages = const [],
  }) => FeedbackThread(
    threadId: 'thread-1',
    publicId: 'pub-1',
    studysetTitle: 'Japanese',
    location: 'halkyon.example/@ada/japanese',
    kind: kind,
    writer: const PublicPerson(handle: 'bob'),
    target: const FeedbackTarget(
      kind: FeedbackTargetKind.studyset,
      item: 'root',
      version: 1,
    ),
    createdAt: DateTime.utc(2026, 12, 30),
    body: 'A typo.',
    messages: messages,
    status: status,
    mine: mine,
    forMe: !mine,
    unseen: true,
  );

  FeedItem post(int id, {FeedItemKind kind = FeedItemKind.post}) => FeedItem(
    id: id,
    kind: kind,
    writtenAt: DateTime.utc(2026, 12, 30),
    by: const PublicPerson(handle: 'bob@mastodon.example', displayName: 'Bob'),
    title: 'Nihongo',
    content: RichContent.plain('Hello there'),
    version: 2,
  );

  test('is off at first: nothing is asked, told or woken', () async {
    discussions = [discussion('a')];
    await opened();
    expect(news.isOn, isFalse);
    expect(gateway.asked, 0);
    expect(gateway.isWoken, isNull);
    expect(system.shown, 0);
  });

  test('once on, tells what is new from then on, once, also after the app '
      'is opened again', () async {
    discussions = [discussion('old')];
    final first = await opened();
    await news.switchTo(isOn: true);
    await first.check();
    expect(gateway.isWoken, isTrue);
    expect(system.shown, 0, reason: 'It was there before.');

    discussions = [discussion('old'), discussion('new')];
    await first.check();
    await first.check();
    expect(system.titles, ['Question new']);
    expect(system.person, 'ada');
    expect(system.shown, 1);

    await first.dispose();
    final again = await opened();
    expect(system.shown, 1);
    discussions = [discussion('old', active: 2), discussion('new')];
    await again.check();
    expect(system.titles, ['Question new', 'Question old']);
  });

  test('takes back what was read elsewhere, and tells of it anew', () async {
    await news.switchTo(isOn: true);
    final notifier = await opened();
    discussions = [discussion('a')];
    await notifier.check();
    expect(system.showing, hasLength(1));

    discussions = [discussion('a', unseen: false)];
    await notifier.check();
    expect(system.showing, isEmpty);

    discussions = [discussion('a', active: 3)];
    await notifier.check();
    expect(system.showing, hasLength(1));
  });

  test('switched off, the instance wakes the device no more, and what '
      'shows goes', () async {
    await news.switchTo(isOn: true);
    final notifier = await opened();
    discussions = [discussion('a')];
    await notifier.check();

    await news.switchTo(isOn: false);
    await notifier.check();
    expect(gateway.isWoken, isFalse);
    expect(system.showing, isEmpty);
    final asked = gateway.asked;
    await notifier.check();
    expect(gateway.asked, asked);
  });

  test('switched off while the instance does not answer, it is told '
      'later', () async {
    await news.switchTo(isOn: true);
    final notifier = await opened();
    gateway.isDown = true;
    await news.switchTo(isOn: false);
    await notifier.check();
    expect(gateway.isWoken, isTrue);
    gateway.isDown = false;
    await notifier.check();
    expect(gateway.isWoken, isFalse);
  });

  test('what the instance does not give now is told later', () async {
    await news.switchTo(isOn: true);
    final notifier = await opened();
    discussions = [discussion('a')];
    gateway.isDown = true;
    await notifier.check();
    expect(system.shown, 0);
    gateway.isDown = false;
    await notifier.check();
    expect(system.shown, 1);
  });

  test('tells of a discussion again only for what came later, not as '
      'something in it is taken back', () async {
    await news.switchTo(isOn: true);
    final notifier = await opened();
    Future<int> shownAfter(int hour) async {
      discussions = [discussion('a', active: hour)];
      await notifier.check();
      return system.shown;
    }

    expect(await shownAfter(3), 1);
    expect(await shownAfter(2), 1);
    expect(await shownAfter(3), 1);
    expect(await shownAfter(4), 2);
  });

  test('takes back what it told to who signs out, not to who closes the '
      'app', () async {
    await news.switchTo(isOn: true);
    final first = await opened();
    discussions = [discussion('a')];
    await first.check();
    await first.dispose();
    expect(system.titles, ['Question a']);

    final second = await opened();
    isSignedOut = true;
    await second.dispose();
    expect(system.titles, isEmpty);
    expect(await shelf.document('told.json').read(), isNull);
  });

  test('tells nothing while the system does not allow it', () async {
    system = FakeSystemNotifications(allowed: false, allowsOnceAsked: false);
    news = await NewsSwitch.open(shelf.document('other.json'), system: system);
    await news.switchTo(isOn: true);
    expect(news.isAllowed, isFalse);
    final notifier = await opened();
    discussions = [discussion('a')];
    await notifier.check();
    expect(system.shown, 0);

    system.allowed = true;
    await news.refresh();
    expect(news.isAllowed, isTrue);
    discussions = [discussion('a'), discussion('b')];
    await notifier.check();
    expect(system.titles, ['Question b']);
  });

  test('the switch is kept on the device', () async {
    await news.switchTo(isOn: true);
    final again = await NewsSwitch.open(
      shelf.document('switch.json'),
      system: system,
    );
    addTearDown(again.dispose);
    expect(again.isOn, isTrue);
  });

  group('says', () {
    Future<News> only() async =>
        (await reader.read(AppLocalizationsEn())).single;

    test('what a discussion is, and leads there', () async {
      discussions = [discussion('a')];
      var it = await only();
      expect(it.body, 'New in the discussion about Japanese');
      expect(it.path, '/discussions/pub-1/a');
      discussions = [discussion('a', active: 0, mine: false)];
      it = await only();
      expect(it.body, 'New question about Japanese');
    });

    test('what became of a report or a suggestion', () async {
      FeedbackMessage reply(String body, {required bool fromAuthor}) =>
          FeedbackMessage(
            id: body,
            by: const PublicPerson(handle: 'x'),
            fromAuthor: fromAuthor,
            body: body,
            createdAt: DateTime.utc(2026, 12, 30),
          );
      Future<(String, String)> of(FeedbackThread it) async {
        threads = [it];
        final news = await only();
        expect(news.path, '/inbox?thread=thread-1');
        return (news.title, news.body);
      }

      expect(await of(thread()), ('New report on Japanese', 'A typo.'));
      expect(
        await of(thread(kind: FeedbackKind.suggestion)),
        ('New suggestion for Japanese', 'A typo.'),
      );
      expect(
        await of(
          thread(
            messages: [
              reply('Where?', fromAuthor: true),
              reply('There.', fromAuthor: false),
            ],
          ),
        ),
        ('Reply to a report on Japanese', 'There.'),
      );
      expect(
        await of(
          thread(
            kind: FeedbackKind.suggestion,
            mine: true,
            status: FeedbackStatus.accepted,
            messages: [reply('Thanks!', fromAuthor: true)],
          ),
        ),
        ('Your suggestion for Japanese was accepted', 'Thanks!'),
      );
      expect(
        (await of(
          thread(
            kind: FeedbackKind.suggestion,
            mine: true,
            status: FeedbackStatus.declined,
          ),
        )).$1,
        'Your suggestion for Japanese was declined',
      );
      expect(
        (await of(thread(mine: true, status: FeedbackStatus.closed))).$1,
        'Your report on Japanese was closed',
      );
    });

    test('who posted what', () async {
      gateway.items = [post(1)];
      var it = await only();
      expect((it.title, it.body), ('Bob', 'Nihongo\nHello there'));
      expect(it.path, '/following');
      gateway.items = [post(1, kind: FeedItemKind.release)];
      it = await only();
      expect(it.body, 'Version 2 of Nihongo released');
    });
  });

  test('a notification has the same ID in every run, and brings back only '
      'what it was given', () {
    News of(String key) =>
        News(key: key, mark: '', title: '', body: '', path: '/');
    expect(of('post/1').id, of('post/1').id);
    expect(of('post/1').id, isNot(of('post/2').id));
    expect(of('post/1').id, inInclusiveRange(0, 0x7fffffff));

    const tap = (person: 'ada', path: '/inbox');
    expect(
      LocalNotifications.tapOf(LocalNotifications.payloadOf(tap)),
      tap,
    );
    for (final payload in [
      null,
      '',
      'x',
      '[]',
      '{"person":"ada"}',
      '{"person":"ada","path":"https://evil.example"}',
    ]) {
      expect(LocalNotifications.tapOf(payload), isNull);
    }
  });
}
