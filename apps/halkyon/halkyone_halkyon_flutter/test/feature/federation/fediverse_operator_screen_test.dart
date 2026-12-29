import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/federation/model/fediverse_report.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_fediverse_operator_gateway.dart';
import '../../support/pump_app.dart';
import '../../support/test_dependencies.dart';

void main() {
  late FakeInstanceOperatorGateway accounts;
  late FakeFediverseOperatorGateway fediverse;

  FediverseReport report(int id, {String host = 'a.example'}) =>
      FediverseReport(
        id: id,
        receivedAt: DateTime.utc(2026, 12, 29, 12),
        host: host,
        text: 'Reason $id',
        account: 'ben',
        handle: 'ben',
        about: [
          const ReportedStudyset(title: 'Grammar'),
          ReportedStudyset(
            title: 'Japanese',
            version: 3,
            page: Uri.parse('https://halkyon.example/s/japanese-x7k2'),
          ),
        ],
      );

  setUp(() {
    accounts = FakeInstanceOperatorGateway()
      ..operates = true
      ..add(
        OperatedAccount(
          id: 'ben',
          handle: 'ben',
          since: DateTime.utc(2026, 10),
        ),
      );
    fediverse = FakeFediverseOperatorGateway(federates: true);
  });

  Future<void> settings(WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        operatorGateway: accounts,
        fediverseOperatorGateway: fediverse,
      ),
      location: RoutePaths.settings,
    );
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester) async {
    await settings(tester);
    await tester.tap(find.text('Fediverse'));
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String action) async {
    await tester.tap(find.byIcon(LucideIcons.ellipsisVertical).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(action));
    await tester.pumpAndSettle();
  }

  testWidgets('nobody but an operator sees it', (tester) async {
    accounts.operates = false;
    await settings(tester);
    expect(find.text('Fediverse'), findsNothing);
  });

  testWidgets('nobody sees it where the instance does not federate', (
    tester,
  ) async {
    fediverse = FakeFediverseOperatorGateway();
    await settings(tester);
    expect(find.text('Accounts and operators'), findsOneWidget);
    expect(find.text('Fediverse'), findsNothing);
  });

  testWidgets('the settings say how many reports wait, and count anew once '
      'one is settled', (tester) async {
    fediverse.waiting.addAll([report(1), report(2)]);
    await settings(tester);
    expect(find.text('2 reports from other servers'), findsOneWidget);
    expect(find.widgetWithText(CountBadge, '2'), findsOneWidget);

    await tester.tap(find.text('Fediverse'));
    await tester.pumpAndSettle();
    expect(find.text('Reason 1'), findsOneWidget);
    expect(find.text('Grammar'), findsNWidgets(2));
    expect(find.text('Japanese · v3'), findsNWidgets(2));
    await choose(tester, 'Done');
    expect(find.text('Reason 1'), findsNothing);
    expect(find.text('Reason 2'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('1 report from another server'), findsOneWidget);
  });

  testWidgets('the account reported is suspended once the operator agrees', (
    tester,
  ) async {
    fediverse.waiting.add(report(1));
    await open(tester);
    await choose(tester, 'Suspend account');
    expect(accounts.accounts['ben']!.suspended, isFalse);
    await tester.tap(find.text('Suspend'));
    await tester.pumpAndSettle();
    expect(accounts.accounts['ben']!.suspended, isTrue);
    expect(find.text('@ben is suspended.'), findsOneWidget);
    expect(find.text('Reason 1'), findsOneWidget, reason: 'Not settled yet.');
  });

  testWidgets("an operator's account is not, and it says why", (tester) async {
    accounts.add(
      OperatedAccount(
        id: 'ben',
        handle: 'ben',
        since: DateTime.utc(2026, 10),
        isOperator: true,
      ),
    );
    fediverse.waiting.add(report(1));
    await open(tester);
    await choose(tester, 'Suspend account');
    await tester.tap(find.text('Suspend'));
    await tester.pumpAndSettle();
    expect(accounts.accounts['ben']!.suspended, isFalse);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('a server is blocked from a report, whose reports go', (
    tester,
  ) async {
    fediverse.waiting.addAll([report(1), report(2, host: 'b.example')]);
    await open(tester);
    await choose(tester, 'Block a.example');
    await tester.tap(find.widgetWithText(FilledButton, 'Block'));
    await tester.pumpAndSettle();
    expect(fediverse.blocked, {'a.example'});
    expect(find.text('Reason 1'), findsNothing);
    expect(find.text('Reason 2'), findsOneWidget);

    await tester.tap(find.text('Unblock'));
    await tester.pumpAndSettle();
    expect(fediverse.blocked, isEmpty);
    expect(find.text('No servers are blocked.'), findsOneWidget);
  });

  testWidgets('a server is blocked by its name, and what is none is not', (
    tester,
  ) async {
    await open(tester);
    Future<void> block(String name) async {
      await tester.enterText(find.byType(TextField), name);
      await tester.tap(find.widgetWithText(TextButton, 'Block'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Block'));
      await tester.pumpAndSettle();
    }

    await block('nonsense');
    expect(
      find.text("That isn't another server's address."),
      findsOneWidget,
    );
    expect(fediverse.blocked, isEmpty);

    await block('c.example');
    expect(fediverse.blocked, {'c.example'});
    expect(find.text('c.example is blocked.'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'c.example'), findsOneWidget);
    expect(find.text('No servers are blocked.'), findsNothing);
  });

  testWidgets('where the instance is not reached: nothing changes, and it '
      'says so', (tester) async {
    fediverse.waiting.add(report(1));
    await open(tester);
    fediverse.isDown = true;
    await choose(tester, 'Done');
    expect(find.text('Reason 1'), findsOneWidget);
    expect(
      find.text("Couldn't reach your instance. Try again."),
      findsOneWidget,
    );
  });
}
