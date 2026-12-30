import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/profile/public_person.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/model/explore_studyset.dart';
import 'package:halkyone_halkyon_flutter/src/feature/federation/model/fediverse_visibility.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/model/feed.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_discussion_gateway.dart';
import '../../support/fake_explore_gateway.dart';
import '../../support/fake_federation_gateway.dart';
import '../../support/fake_feed_gateway.dart';
import '../../support/pump_app.dart';
import '../../support/test_dependencies.dart';

void main() {
  late FakeFeedGateway feed;
  late FakeDiscussionGateway discussions;

  setUp(() {
    feed = FakeFeedGateway();
    discussions = FakeDiscussionGateway();
  });

  const japanese = FeedSource(
    id: 'https://halkyon.example/ap/actors/japanese',
    kind: FeedSourceKind.studyset,
    name: '@japanese-x7k2@halkyon.example',
    displayName: 'Japanese',
  );
  const bob = FeedSource(
    id: 'https://mastodon.example/users/bob',
    kind: FeedSourceKind.person,
    name: '@bob@mastodon.example',
    isAccepted: false,
  );

  FeedItem item(int id, {String title = '', RichContent? content}) => FeedItem(
    id: id,
    kind: FeedItemKind.post,
    writtenAt: DateTime.utc(2026, 12, 30),
    by: const PublicPerson(
      handle: 'bob@mastodon.example',
      displayName: 'Bob (@bob@mastodon.example)',
    ),
    title: title,
    content: content,
    url: Uri.parse('https://mastodon.example/@bob/$id'),
  );

  final studyset = ExploreStudyset(
    publicId: 'pub-1',
    location: 'halkyon.eu/@carol/japanese',
    handle: 'carol',
    version: 1,
    releasedAt: DateTime.utc(2026, 12),
    title: 'Japanese N5',
    description: RichContent.empty(),
    license: 'CC-BY-SA-4.0',
  );

  Future<void> show(
    WidgetTester tester,
    String location, {
    FakeExploreGateway? explore,
    FakeStudysetGateway? studysets,
    FakeNoteGateway? notes,
    bool isOffered = true,
  }) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        feedGateway: feed,
        studysetGateway: studysets,
        noteGateway: notes,
        discussionGateway: discussions,
        exploreGateway: explore ?? FakeExploreGateway(published: [studyset]),
        federationGateway: FakeFederationGateway(
          FediverseVisibility(isOffered: isOffered, isOn: isOffered),
        ),
      ),
      location: location,
    );
    await tester.pumpAndSettle();
  }

  /// What the app opens in a browser.
  List<String> opened(WidgetTester tester) {
    final opened = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/url_launcher'),
      (call) async {
        if (call.arguments case {'url': final String url}) {
          opened.add(url);
        }
        return true;
      },
    );
    return opened;
  }

  testWidgets('Explore leads to it only where the instance federates', (
    tester,
  ) async {
    await show(tester, RoutePaths.explore, isOffered: false);
    expect(find.byTooltip('Following'), findsNothing);
  });

  testWidgets('it opens from Explore, and says how to begin', (tester) async {
    await show(tester, RoutePaths.explore);
    await tester.tap(find.byTooltip('Following'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing here yet'), findsOneWidget);
  });

  testWidgets('a post says who wrote it and through whom it came, and opens '
      'where it is, as what it links to does', (tester) async {
    final urls = opened(tester);
    feed.items = [
      FeedItem(
        id: 1,
        kind: FeedItemKind.post,
        writtenAt: DateTime.utc(2026, 12, 30),
        by: const PublicPerson(
          handle: 'bob@mastodon.example',
          displayName: 'Bob (@bob@mastodon.example)',
        ),
        through: const ['The club'],
        content: RichContent.plain('Read this.'),
        url: Uri.parse('https://mastodon.example/@bob/1'),
        link: Uri.parse('https://news.example/article'),
      ),
    ];
    await show(tester, RoutePaths.feed);
    expect(find.textContaining('Bob (@bob@mastodon.example)'), findsOneWidget);
    expect(find.text('Through The club'), findsOneWidget);
    expect(find.text('Read this.', findRichText: true), findsOneWidget);
    await tester.tap(find.text('Open news.example'));
    await tester.tap(find.text('Open original'));
    await tester.pumpAndSettle();
    expect(urls, [
      'https://news.example/article',
      'https://mastodon.example/@bob/1',
    ]);
  });

  testWidgets('a post is answered, and the answer taken back', (tester) async {
    feed.items = [item(1, title: 'A post')];
    await show(tester, RoutePaths.feed);
    await tester.tap(find.text('Reply'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Everyone can read'), findsOneWidget);

    feed.isDown = true;
    await tester.enterText(find.byType(TextField), 'I agree');
    await tester.pump();
    await tester.tap(find.text('Post'));
    await tester.pumpAndSettle();
    expect(
      find.text("Couldn't reach your instance. Try again."),
      findsOneWidget,
    );
    expect(find.text('I agree'), findsOneWidget, reason: 'Nothing is lost.');

    feed.isDown = false;
    await tester.tap(find.text('Post'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(find.text('I agree'), findsOneWidget);
    expect(feed.answered.single.$1, 1);

    await tester.tap(find.byTooltip('Delete reply'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete reply'));
    await tester.pumpAndSettle();
    expect(find.text('I agree'), findsNothing);
    expect(feed.answered, isEmpty);
  });

  testWidgets('answers are listed also when their post is not shown, and '
      'taken back there', (tester) async {
    await feed.reply(7, 'Long ago');
    await show(tester, RoutePaths.feed);
    await tester.tap(find.byTooltip('Whom you follow'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Your replies'));
    await tester.pumpAndSettle();
    expect(find.text('To @bob@mastodon.example'), findsOneWidget);
    expect(find.text('Long ago'), findsOneWidget);

    Future<void> delete() async {
      await tester.tap(find.byTooltip('Delete reply'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete reply'));
      await tester.pumpAndSettle();
    }

    feed.isDown = true;
    await delete();
    expect(find.text('Long ago'), findsOneWidget);
    feed.isDown = false;
    await delete();
    expect(find.text('Long ago'), findsNothing);
    expect(
      find.text('You have not replied to any posts yet.'),
      findsOneWidget,
    );
  });

  testWidgets('who wrote a post is blocked, with all they wrote', (
    tester,
  ) async {
    feed.items = [item(1, title: 'One'), item(2, title: 'Two')];
    await show(tester, RoutePaths.feed);
    Future<void> block() async {
      await tester.tap(find.byIcon(LucideIcons.ellipsisVertical).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Block Bob (@bob@mastodon.example)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Block'));
      await tester.pumpAndSettle();
    }

    feed.isDown = true;
    await block();
    expect(find.text('One'), findsOneWidget);
    feed.isDown = false;
    await block();
    expect(find.text('One'), findsNothing);
    expect(find.text('Two'), findsNothing);
  });

  const cem = PublicPerson(
    handle: 'cem@mastodon.example',
    displayName: 'Cem (@cem@mastodon.example)',
  );
  FeedComment comment(int id, String text, {String to = ''}) => FeedComment(
    id: id,
    by: cem,
    to: to,
    content: RichContent.plain(text),
    url: Uri.parse('https://mastodon.example/@cem/$id'),
    writtenAt: DateTime.utc(2026, 12, 30),
  );

  testWidgets("a post's replies open with it, are answered, and the answers "
      'taken back', (tester) async {
    feed
      ..items = [item(1, title: 'A post')]
      ..comments[1] = [
        comment(7, 'I doubt it'),
        comment(8, 'Me too', to: '@cem@mastodon.example'),
      ];
    await show(tester, RoutePaths.feed);
    await tester.tap(find.text('Replies'));
    await tester.pumpAndSettle();
    expect(find.text('A post'), findsOneWidget);
    expect(find.text('I doubt it', findRichText: true), findsOneWidget);
    expect(find.textContaining('To @cem@mastodon.example'), findsOneWidget);
    expect(
      find.text('There may be more replies where the post is.'),
      findsOneWidget,
    );

    Future<void> answer(int index, String text) async {
      await tester.tap(find.text('Reply').at(index));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), text);
      await tester.pump();
      await tester.tap(find.text('Post'));
      await tester.pumpAndSettle();
    }

    await answer(1, 'Why?');
    expect(feed.answeredComments.values, [7]);
    await answer(0, 'I agree');
    expect(find.text('Why?'), findsOneWidget);
    expect(find.text('I agree'), findsOneWidget);

    await tester.tap(find.byTooltip('Delete reply').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete reply'));
    await tester.pumpAndSettle();
    expect(find.text('Why?'), findsNothing);

    // The feed shows what was answered to the post itself.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('I agree'), findsOneWidget);
  });

  testWidgets('who wrote a reply is blocked', (tester) async {
    feed
      ..items = [item(1, title: 'A post')]
      ..comments[1] = [comment(7, 'Nonsense')];
    await show(tester, RoutePaths.feed);
    await tester.tap(find.text('Replies'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(LucideIcons.ellipsisVertical).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Block Cem (@cem@mastodon.example)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Block'));
    await tester.pumpAndSettle();
    expect(find.text('Nonsense', findRichText: true), findsNothing);
    expect(
      find.text('No replies found. There may be some where the post is.'),
      findsOneWidget,
    );
  });

  testWidgets('replies that can not be read are tried again', (tester) async {
    feed.items = [item(1, title: 'A post')];
    await show(tester, RoutePaths.feed);
    feed.isDown = true;
    await tester.tap(find.text('Replies'));
    await tester.pumpAndSettle();
    expect(find.text('A post'), findsNothing);
    feed.isDown = false;
    await tester.tap(find.byTooltip('Refresh'));
    await tester.pumpAndSettle();
    expect(find.text('A post'), findsOneWidget);
  });

  testWidgets('a note is written from a post, tied to it, in the studyset '
      'chosen', (tester) async {
    final studysets = FakeStudysetGateway()
      ..receiveRemoteChange(
        'go',
        encodeStudysetPayload(StudysetContent.titled('Go')),
      );
    final notes = FakeNoteGateway();
    feed.items = [item(1, content: RichContent.plain('Share by sending'))];
    await show(
      tester,
      RoutePaths.feed,
      studysets: studysets,
      notes: notes,
    );
    await tester.tap(find.byIcon(LucideIcons.ellipsisVertical));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Write a note'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Go'));
    await tester.pumpAndSettle();
    expect(find.text('Share by sending'), findsOneWidget);
    await tester.tap(find.text('Save note'));
    await tester.pumpAndSettle();

    final repository = NoteRepository(notes);
    addTearDown(repository.dispose);
    final note = (await repository.notesOf('go')).single;
    expect(note.content.body.plainText, contains('Share by sending'));
    expect(note.content.web!.address, 'https://mastodon.example/@bob/1');
    expect(note.content.web!.quote, 'Share by sending');
    expect(feed.answered, isEmpty, reason: 'It is private.');
  });

  testWidgets('a question opens its discussion', (tester) async {
    final question = discussions.addQuestion('Why は?');
    feed.items = [
      FeedItem(
        id: 1,
        kind: FeedItemKind.question,
        writtenAt: DateTime.utc(2026, 12, 30),
        title: 'Why は?',
        studysetTitle: 'Japanese › Grammar',
        publicId: 'pub-1',
        questionId: question.question.id,
      ),
    ];
    await show(tester, RoutePaths.feed);
    expect(find.textContaining('Japanese › Grammar'), findsOneWidget);
    expect(find.text('Reply'), findsNothing);
    await tester.tap(find.text('Open discussion'));
    await tester.pumpAndSettle();
    expect(discussions.seen, [question.question.id]);
  });

  testWidgets('more is read when asked for', (tester) async {
    feed
      ..pageSize = 2
      ..items = [for (var i = 1; i <= 3; i++) item(i, title: 'Post $i')];
    await show(tester, RoutePaths.feed);
    expect(find.text('Post 3'), findsNothing);
    await tester.tap(find.text('Show more'));
    await tester.pumpAndSettle();
    expect(find.text('Post 1'), findsOneWidget);
    expect(find.text('Post 3'), findsOneWidget);
    expect(find.text('Show more'), findsNothing);
  });

  testWidgets('not read, it can be tried again', (tester) async {
    feed.isDown = true;
    await show(tester, RoutePaths.feed);
    expect(find.text('Nothing here yet'), findsNothing);
    feed
      ..isDown = false
      ..items = [item(1, title: 'Here')];
    await tester.tap(find.byTooltip('Refresh'));
    await tester.pumpAndSettle();
    expect(find.text('Here'), findsOneWidget);
  });

  testWidgets('somebody is followed by their address, and no longer', (
    tester,
  ) async {
    feed.known['@bob@mastodon.example'] = bob;
    await show(tester, RoutePaths.feed);
    await tester.tap(find.byTooltip('Whom you follow'));
    await tester.pumpAndSettle();
    expect(find.text("You don't follow anyone yet."), findsOneWidget);

    Future<void> follow(String address) async {
      await tester.tap(find.text('Follow'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), address);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
    }

    await follow('@nobody@mastodon.example');
    expect(
      find.text('Nobody who can be followed was found there.'),
      findsOneWidget,
    );
    await follow(' @bob@mastodon.example ');
    expect(find.text('@bob@mastodon.example'), findsOneWidget);
    expect(find.text("Hasn't agreed yet"), findsOneWidget);

    await tester.tap(find.byIcon(LucideIcons.ellipsisVertical));
    await tester.pumpAndSettle();
    expect(find.text('Choose studysets'), findsNothing);
    await tester.tap(find.text('Unfollow'));
    await tester.pumpAndSettle();
    expect(feed.followed, isEmpty);
    expect(find.text("You don't follow anyone yet."), findsOneWidget);
  });

  testWidgets('studysets inside one followed are switched off with what is '
      'inside of them', (tester) async {
    feed.followed[japanese.id] = japanese;
    feed.inside[japanese.id] = const [
      FeedBranch(id: 'g', title: 'Grammar', depth: 1, isShown: true),
      FeedBranch(id: 'k', title: 'Katakana', depth: 2, isShown: true),
      FeedBranch(id: 'v', title: 'Vocabulary', depth: 1, isShown: true),
    ];
    await show(tester, RoutePaths.feed);
    await tester.tap(find.byTooltip('Whom you follow'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(LucideIcons.ellipsisVertical));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose studysets'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Grammar'));
    await tester.pumpAndSettle();

    SwitchListTile tile(String title) => tester.widget(
      find.widgetWithText(SwitchListTile, title),
    );
    expect(tile('Grammar').value, isFalse);
    expect(tile('Katakana').value, isFalse);
    expect(tile('Katakana').onChanged, isNull);
    expect(tile('Vocabulary').value, isTrue);

    feed.isDown = true;
    await tester.tap(find.text('Vocabulary'));
    await tester.pumpAndSettle();
    expect(tile('Vocabulary').value, isTrue);
    expect(
      find.text("Couldn't reach your instance. Try again."),
      findsOneWidget,
    );
  });

  testWidgets('a studyset is followed from its summary, where its author is '
      'visible', (tester) async {
    await show(tester, RoutePaths.explore);
    await tester.tap(find.text('Japanese N5'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Follow'));
    await tester.pumpAndSettle();
    expect(find.textContaining("can't be followed"), findsOneWidget);

    feed.known['pub-1'] = japanese;
    await tester.tap(find.text('Follow'));
    await tester.pumpAndSettle();
    expect(find.textContaining("can't be followed"), findsNothing);
    expect(feed.followed.keys, [japanese.id]);
  });

  testWidgets('the studyset a release is of is added from there, one of '
      'another instance by its address', (tester) async {
    const address = 'halkyon.li/s/nihongo-ab23';
    final explore = FakeExploreGateway(published: [studyset])
      ..elsewhere[address] = ExploreStudyset(
        publicId: 'b5a5bb09-9d1c-5b57-8a4a-3b0f3d6f1c11',
        location: address,
        elsewhere: 'halkyon.li',
        handle: 'emi@halkyon.li',
        version: 2,
        releasedAt: DateTime.utc(2026, 12),
        title: 'Nihongo',
        description: RichContent.empty(),
        license: 'CC-BY-4.0',
      );
    feed.items = [
      FeedItem(
        id: 1,
        kind: FeedItemKind.post,
        writtenAt: DateTime.utc(2026, 12, 30),
        title: 'A release elsewhere',
        studysetAddress: address,
      ),
      FeedItem(
        id: 2,
        kind: FeedItemKind.release,
        writtenAt: DateTime.utc(2026, 12, 29),
        title: 'A release here',
        publicId: 'pub-1',
        version: 1,
      ),
      item(3, title: 'Only a post'),
    ];
    await show(tester, RoutePaths.feed, explore: explore);
    expect(find.text('Add'), findsNWidgets(2));
    await tester.tap(find.text('Add').first);
    await tester.pumpAndSettle();
    expect(explore.sought, [(address, fresh: true)]);
    expect(find.text('Nihongo'), findsOneWidget);
    expect(find.text('From halkyon.li'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add').last);
    await tester.pumpAndSettle();
    expect(find.text('Japanese N5'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    explore.published = const [];
    await tester.tap(find.text('Add').last);
    await tester.pumpAndSettle();
    expect(find.textContaining("There's no studyset there"), findsOneWidget);
  });
}
