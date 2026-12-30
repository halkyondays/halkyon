import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_halkyon_core/core/profile/public_person.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/feedback/model/feedback.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations_en.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/federation/model/fediverse_visibility.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/model/feed.dart';
import 'package:halkyone_halkyon_flutter/src/feature/news/data/news_notifier.dart';
import 'package:halkyone_halkyon_flutter/src/feature/news/data/news_reader.dart';
import 'package:halkyone_halkyon_flutter/src/feature/news/data/news_switch.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_federation_gateway.dart';
import '../../support/fake_feed_gateway.dart';
import '../../support/fake_news.dart';
import '../../support/pump_app.dart';
import '../../support/test_dependencies.dart';

void main() {
  late FakeSystemNotifications system;
  late FakeFeedGateway feed;
  late NewsSwitch news;

  const bob = FeedSource(
    id: 'https://mastodon.example/users/bob',
    kind: FeedSourceKind.person,
    name: '@bob@mastodon.example',
  );

  setUp(() {
    system = FakeSystemNotifications();
    feed = FakeFeedGateway()..followed[bob.id] = bob;
  });

  Future<void> show(
    WidgetTester tester,
    String location, {
    bool hasNotifications = true,
  }) async {
    tester.view.physicalSize = const Size(1200, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final shelf = MemoryDocumentShelf();
    news = await NewsSwitch.open(shelf.document('news.json'), system: system);
    addTearDown(news.dispose);
    final gateway = FakeNewsGateway();
    await pumpApp(
      tester,
      testDependencies(
        feedGateway: feed,
        federationGateway: FakeFederationGateway(
          const FediverseVisibility(isOffered: true, isOn: true),
        ),
        feedbackServerGateway: FakeFeedbackServerGateway(
          threads: [
            FeedbackThread(
              threadId: 'thread-1',
              publicId: 'pub-1',
              studysetTitle: 'Japanese',
              location: 'halkyon.example/@ada/japanese',
              kind: FeedbackKind.report,
              category: ReportCategory.values.first,
              writer: const PublicPerson(handle: 'cem'),
              target: const FeedbackTarget(
                kind: FeedbackTargetKind.studyset,
                item: 'root',
                version: 1,
              ),
              createdAt: DateTime.utc(2026, 12, 30),
              body: 'The third card is wrong.',
              forMe: true,
              unseen: true,
            ),
          ],
        ),
        news: hasNotifications ? news : null,
        newsNotifier: hasNotifications
            ? NewsNotifier(
                news,
                person: 'ada',
                gateway: gateway,
                reader: NewsReader(
                  discussions: () async => const [],
                  feedback: () async => const [],
                  posts: gateway.posts,
                ),
                texts: () async => AppLocalizationsEn(),
                told: shelf.document('told.json'),
                isSignedOut: () => false,
              )
            : null,
      ),
      location: location,
    );
    await tester.pumpAndSettle();
  }

  final onThisDevice = find.widgetWithText(
    SwitchListTile,
    'Notify me on this device',
  );

  testWidgets('Settings switches them on, asking the system', (tester) async {
    system.allowed = false;
    await show(tester, RoutePaths.settings);
    expect(tester.widget<SwitchListTile>(onThisDevice).value, isFalse);

    await tester.tap(onThisDevice);
    await tester.pumpAndSettle();
    expect(news.isOn, isTrue);
    expect(system.allowed, isTrue);
    expect(
      find.text('You are notified while Halkyon is running.'),
      findsOneWidget,
    );

    await tester.tap(onThisDevice);
    await tester.pumpAndSettle();
    expect(news.isOn, isFalse);
  });

  testWidgets('refused by the system, it leads to its settings', (
    tester,
  ) async {
    system
      ..allowed = false
      ..allowsOnceAsked = false;
    await show(tester, RoutePaths.settings);
    await tester.tap(onThisDevice);
    await tester.pumpAndSettle();
    expect(
      find.text("Your device doesn't let Halkyon show notifications."),
      findsOneWidget,
    );
    await tester.tap(find.text('Open device settings'));
    expect(system.settingsOpened, 1);
  });

  testWidgets('without notifications, as in a browser, nothing is offered', (
    tester,
  ) async {
    await show(tester, RoutePaths.settings, hasNotifications: false);
    expect(onThisDevice, findsNothing);
  });

  testWidgets('the bell is off at first, and offers to switch this device '
      'on too', (tester) async {
    await show(tester, RoutePaths.feed);
    await tester.tap(find.byTooltip('Whom you follow'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Notify me'));
    await tester.pumpAndSettle();
    expect(feed.followed[bob.id]!.notifies, isTrue);
    expect(find.byTooltip("Don't notify me"), findsOneWidget);

    await tester.tap(find.text('Switch on'));
    await tester.pumpAndSettle();
    expect(news.isOn, isTrue);

    await tester.tap(find.byTooltip("Don't notify me"));
    await tester.pumpAndSettle();
    expect(feed.followed[bob.id]!.notifies, isFalse);
  });

  testWidgets('a notification tapped opens what it is about, but not for '
      'another person', (tester) async {
    await show(tester, RoutePaths.home);
    final path = RoutePaths.inboxAt('thread-1');
    system.tapped.add((person: 'somebody else', path: path));
    await tester.pumpAndSettle();
    expect(find.text('The third card is wrong.'), findsNothing);

    system.tapped.add((person: 'ada', path: path));
    await tester.pumpAndSettle();
    expect(find.text('The third card is wrong.'), findsOneWidget);
  });
}
