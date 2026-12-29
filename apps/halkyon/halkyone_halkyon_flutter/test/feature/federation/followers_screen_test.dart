import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/federation/model/fediverse_follower.dart';
import 'package:halkyone_halkyon_flutter/src/feature/federation/model/fediverse_visibility.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_federation_gateway.dart';
import '../../support/pump_app.dart';
import '../../support/test_dependencies.dart';

void main() {
  FakeFederationGateway federating() => FakeFederationGateway(
    const FediverseVisibility(
      isOffered: true,
      isOn: true,
      address: '@ada@halkyon.eu',
    ),
  );

  void follows(FakeFederationGateway federation, FediverseFollower follower) =>
      federation.following[follower.id] = follower;

  const bob = FediverseFollower(
    id: 'https://a.example/bob',
    name: '@bob@a.example',
    displayName: 'Bob',
    followsPerson: true,
    studysets: ['Grammar'],
  );
  const cem = FediverseFollower(
    id: 'https://b.example/cem',
    name: '@cem@b.example',
    studysets: ['Japanese'],
  );

  Future<void> open(
    WidgetTester tester,
    FakeFederationGateway federation, {
    Size size = const Size(900, 2600),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(federationGateway: federation),
      location: RoutePaths.settings,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Followers'));
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String name, String action) async {
    await tester.tap(
      find.descendant(
        of: find.ancestor(of: find.text(name), matching: find.byType(ListTile)),
        matching: find.byIcon(LucideIcons.ellipsisVertical),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(action));
    await tester.pumpAndSettle();
  }

  testWidgets('only who is visible is led to their followers', (tester) async {
    tester.view.physicalSize = const Size(900, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        federationGateway: FakeFederationGateway(
          const FediverseVisibility(
            isOffered: true,
            address: '@ada@halkyon.eu',
          ),
        ),
      ),
      location: RoutePaths.settings,
    );
    await tester.pumpAndSettle();
    expect(find.text('Followers'), findsNothing);
  });

  testWidgets('nobody follows: it says so', (tester) async {
    await open(tester, federating());
    expect(
      find.text('Nobody follows you or your studysets yet.'),
      findsOneWidget,
    );
    expect(find.text('Blocked'), findsNothing);
  });

  testWidgets('each is listed with what they follow, and removed once the '
      'person agrees', (tester) async {
    final federation = federating();
    follows(federation, bob);
    follows(federation, cem);
    await open(tester, federation);
    expect(find.text('@bob@a.example\nFollows you, Grammar'), findsOneWidget);
    expect(find.text('Follows Japanese'), findsOneWidget);

    await choose(tester, 'Bob', 'Remove');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(federation.following, hasLength(2));

    await choose(tester, 'Bob', 'Remove');
    await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
    await tester.pumpAndSettle();
    expect(find.text('Bob'), findsNothing);
    expect(federation.following.keys, [cem.id]);
    expect(federation.blocks, isEmpty);
  });

  testWidgets('one blocked is listed as such, until unblocked', (tester) async {
    final federation = federating();
    follows(federation, bob);
    await open(tester, federation);

    await choose(tester, 'Bob', 'Block');
    await tester.tap(find.widgetWithText(FilledButton, 'Block'));
    await tester.pumpAndSettle();
    expect(federation.blocks.keys, [bob.id]);
    expect(find.text('Blocked'), findsOneWidget);
    expect(find.text('@bob@a.example'), findsOneWidget);

    await tester.tap(find.text('Unblock'));
    await tester.pumpAndSettle();
    expect(federation.blocks, isEmpty);
    expect(find.text('@bob@a.example'), findsNothing);
  });

  testWidgets('more are read as the end comes near', (tester) async {
    final federation = federating();
    for (var i = 100; i < 160; i++) {
      follows(
        federation,
        FediverseFollower(id: 'https://a.example/$i', name: '@p$i@a.example'),
      );
    }
    await open(tester, federation, size: const Size(900, 7000));
    expect(find.text('@p100@a.example'), findsOneWidget);
    expect(find.text('@p159@a.example'), findsOneWidget);
  });

  testWidgets('where the instance is not reached: nothing changes, and it '
      'says so', (tester) async {
    final federation = federating();
    follows(federation, bob);
    await open(tester, federation);
    federation.isDown = true;
    await choose(tester, 'Bob', 'Block');
    await tester.tap(find.widgetWithText(FilledButton, 'Block'));
    await tester.pumpAndSettle();
    expect(find.text('Bob'), findsOneWidget);
    expect(
      find.text("Couldn't reach your instance. Try again."),
      findsOneWidget,
    );
  });

  testWidgets('not read, it can be tried again', (tester) async {
    final federation = federating();
    follows(federation, bob);
    await open(tester, federation);
    await tester.pageBack();
    await tester.pumpAndSettle();
    federation.isDown = true;
    await tester.tap(find.text('Followers'));
    await tester.pumpAndSettle();
    expect(find.text('Bob'), findsNothing);
    federation.isDown = false;
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.text('Bob'), findsOneWidget);
  });
}
