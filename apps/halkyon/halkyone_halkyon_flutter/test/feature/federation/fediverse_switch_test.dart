import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/federation/model/fediverse_visibility.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_federation_gateway.dart';
import '../../support/pump_app.dart';
import '../../support/test_dependencies.dart';

void main() {
  final visible = find.widgetWithText(
    SwitchListTile,
    'Visible in the fediverse',
  );
  const off = FediverseVisibility(isOffered: true, address: '@ada@halkyon.eu');

  Future<void> showSettings(
    WidgetTester tester,
    FakeFederationGateway federation,
  ) async {
    tester.view.physicalSize = const Size(900, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(federationGateway: federation),
      location: RoutePaths.settings,
    );
    await tester.pumpAndSettle();
  }

  bool isOn(WidgetTester tester) =>
      tester.widget<SwitchListTile>(visible).value;

  testWidgets('nobody is offered it where the instance does not federate, or '
      'does not answer', (tester) async {
    await showSettings(tester, FakeFederationGateway());
    expect(visible, findsNothing);

    await showSettings(tester, FakeFederationGateway(off)..isDown = true);
    expect(visible, findsNothing);
  });

  testWidgets('it is off until the person switches it on and agrees to what '
      'that does', (tester) async {
    final federation = FakeFederationGateway(off);
    await showSettings(tester, federation);
    expect(isOn(tester), isFalse);
    expect(find.text('@ada@halkyon.eu'), findsNothing);

    await tester.tap(visible);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(isOn(tester), isFalse);
    expect(federation.standing.isOn, isFalse);

    await tester.tap(visible);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Make visible'));
    await tester.pumpAndSettle();
    expect(isOn(tester), isTrue);
    expect(federation.standing.isOn, isTrue);
    expect(find.text('@ada@halkyon.eu'), findsOneWidget);

    // Off goes at once.
    await tester.tap(visible);
    await tester.pumpAndSettle();
    expect(isOn(tester), isFalse);
    expect(federation.standing.isOn, isFalse);
  });

  testWidgets('without a profile it can not be switched on', (tester) async {
    await showSettings(
      tester,
      FakeFederationGateway(const FediverseVisibility(isOffered: true)),
    );
    expect(tester.widget<SwitchListTile>(visible).onChanged, isNull);
    expect(find.text('Needs a public profile first.'), findsOneWidget);
  });

  testWidgets('it stays as it was where the instance is not reached, and says '
      'so', (tester) async {
    final federation = FakeFederationGateway(
      const FediverseVisibility(
        isOffered: true,
        isOn: true,
        address: '@ada@halkyon.eu',
      ),
    );
    await showSettings(tester, federation);
    federation.isDown = true;
    await tester.tap(visible);
    await tester.pumpAndSettle();
    expect(isOn(tester), isTrue);
    expect(
      find.text("Couldn't reach your instance. Try again."),
      findsOneWidget,
    );
  });
}
