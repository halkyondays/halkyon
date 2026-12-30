import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/background/data/background_switch.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_background.dart';
import '../../support/pump_app.dart';
import '../../support/test_dependencies.dart';

void main() {
  late BackgroundSwitch background;

  Future<void> show(WidgetTester tester, FakeBackgroundHost? host) async {
    tester.view.physicalSize = const Size(1200, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    if (host != null) {
      background = await BackgroundSwitch.open(
        MemoryDocumentShelf().document('background.json'),
        host: host,
        texts: () async => (open: 'Open', quit: 'Quit'),
      );
      addTearDown(background.dispose);
    }
    await pumpApp(
      tester,
      testDependencies(background: host == null ? null : background),
      location: RoutePaths.settings,
    );
    await tester.pumpAndSettle();
  }

  final stays = find.widgetWithText(
    SwitchListTile,
    'Keep running in the background',
  );
  final atLogin = find.widgetWithText(
    SwitchListTile,
    'Start when I sign in to this computer',
  );

  testWidgets('both are off at first, starting with the computer offered '
      'once the first is on', (tester) async {
    final host = FakeBackgroundHost();
    await show(tester, host);
    expect(tester.widget<SwitchListTile>(stays).value, isFalse);
    expect(atLogin, findsNothing);

    await tester.tap(stays);
    await tester.pumpAndSettle();
    expect(host.menu, isNotNull);
    expect(tester.widget<SwitchListTile>(atLogin).value, isFalse);

    await tester.tap(atLogin);
    await tester.pumpAndSettle();
    expect(host.startsApp, isTrue);

    await tester.tap(stays);
    await tester.pumpAndSettle();
    expect(atLogin, findsNothing);
    expect(host.startsApp, isFalse);
  });

  testWidgets('without an icon it says that closing quits, and does not '
      'start by itself', (tester) async {
    await show(tester, FakeBackgroundHost(showsIcons: false));
    await tester.tap(stays);
    await tester.pumpAndSettle();
    expect(find.textContaining('AppIndicator'), findsOneWidget);
    expect(tester.widget<SwitchListTile>(atLogin).onChanged, isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets('starting with the computer is left out where it can not be '
      'asked for', (tester) async {
    await show(tester, FakeBackgroundHost(startsApp: null));
    await tester.tap(stays);
    await tester.pumpAndSettle();
    expect(atLogin, findsNothing);
  });

  testWidgets('nothing is offered but on a desktop', (tester) async {
    await show(tester, null);
    expect(stays, findsNothing);
  });
}
