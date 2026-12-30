import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_halkyon_flutter/src/feature/background/data/background_host.dart';
import 'package:halkyone_halkyon_flutter/src/feature/background/data/background_switch.dart';

import '../../support/fake_background.dart';

void main() {
  late MemoryDocumentShelf shelf;
  late FakeBackgroundHost host;
  late BackgroundTexts texts;

  setUp(() {
    shelf = MemoryDocumentShelf();
    host = FakeBackgroundHost();
    texts = (open: 'Open Halkyon', quit: 'Quit');
  });

  Future<BackgroundSwitch> open({bool startedHidden = false}) async {
    final background = await BackgroundSwitch.open(
      shelf.document('background.json'),
      host: host,
      texts: () async => texts,
      startedHidden: startedHidden,
    );
    addTearDown(background.dispose);
    return background;
  }

  testWidgets('is off at first: closing quits, and nothing starts by itself', (
    tester,
  ) async {
    final background = await open();
    expect(background.isOn, isFalse);
    expect(background.startsAtLogin, isFalse);
    expect(host.menu, isNull);
  });

  testWidgets('once on, stays, also after the app is opened again', (
    tester,
  ) async {
    await (await open()).switchTo(isOn: true);
    expect(host.menu, texts);

    host = FakeBackgroundHost();
    final again = await open();
    expect(again.isOn, isTrue);
    expect(again.hasIcon, isTrue);
    expect(host.menu, texts);
  });

  testWidgets('switched off, it quits as before and starts by itself no '
      'more', (tester) async {
    final background = await open();
    await background.switchTo(isOn: true);
    await background.startAtLogin(starts: true);
    expect(background.startsAtLogin, isTrue);
    await background.switchTo(isOn: false);
    expect(host.menu, isNull);
    expect(host.startsApp, isFalse);
    expect(background.startsAtLogin, isFalse);
  });

  testWidgets('says what the system did, not what was asked', (tester) async {
    host = FakeBackgroundHost(allowsLogin: false);
    final background = await open();
    await background.switchTo(isOn: true);
    await background.startAtLogin(starts: true);
    expect(background.startsAtLogin, isFalse);
  });

  testWidgets('tells as the icon comes and goes', (tester) async {
    final background = await open();
    await background.switchTo(isOn: true);
    var told = 0;
    background.addListener(() => told++);
    host.hasIcon.value = false;
    expect((told, background.hasIcon), (1, false));
  });

  testWidgets('the menu follows the language, at the latest as the window '
      'goes', (tester) async {
    await (await open()).switchTo(isOn: true);
    void go(AppLifecycleState state) =>
        tester.binding.handleAppLifecycleStateChanged(state);
    go(AppLifecycleState.inactive);
    go(AppLifecycleState.hidden);
    await tester.pump();
    expect(host.stayed, 1);
    go(AppLifecycleState.inactive);
    go(AppLifecycleState.resumed);

    texts = (open: 'Halkyon öffnen', quit: 'Beenden');
    go(AppLifecycleState.inactive);
    go(AppLifecycleState.hidden);
    await tester.pump();
    expect(host.menu, texts);
    go(AppLifecycleState.inactive);
    go(AppLifecycleState.resumed);
  });

  group('started without its window', () {
    testWidgets('it waits for its icon, then shows the window after all', (
      tester,
    ) async {
      await shelf.document('background.json').write('{"on":true}');
      host = FakeBackgroundHost(showsIcons: false);
      await open(startedHidden: true);
      await tester.pump(const Duration(seconds: 59));
      expect(host.opened, 0);
      await tester.pump(const Duration(seconds: 2));
      expect(host.opened, 1);
    });

    testWidgets('with its icon it stays hidden', (tester) async {
      await shelf.document('background.json').write('{"on":true}');
      await open(startedHidden: true);
      await tester.pump(const Duration(minutes: 2));
      expect(host.opened, 0);
    });

    testWidgets('an icon that comes late is soon enough', (tester) async {
      await shelf.document('background.json').write('{"on":true}');
      host = FakeBackgroundHost(showsIcons: false);
      await open(startedHidden: true);
      await tester.pump(const Duration(seconds: 20));
      host.hasIcon.value = true;
      await tester.pump(const Duration(minutes: 2));
      expect(host.opened, 0);
    });

    testWidgets('while it is off, the window shows at once', (tester) async {
      await open(startedHidden: true);
      expect(host.opened, 1);
    });
  });
}
