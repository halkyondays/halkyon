// The library's bus runs on Linux alone.
@TestOn('linux')
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:dbus/dbus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/background/data/linux_background.dart';
import 'package:halkyone_halkyon_flutter/src/feature/background/data/login_start.dart';
import 'package:halkyone_halkyon_flutter/src/feature/background/data/runner_background.dart';
import 'package:halkyone_halkyon_flutter/src/feature/background/data/running_app.dart';
import 'package:path/path.dart' as p;

import '../../support/eventually.dart';

/// The top bar's watcher, as GNOME's AppIndicator extension runs it: whose
/// item was registered, and where.
class _Watcher() extends DBusObject {
  this : super(DBusObjectPath('/StatusNotifierWatcher'));

  (String, String)? item;

  /// Whether a top bar shows what is registered; null for a watcher that
  /// doesn't say.
  bool? hasHost;

  Future<void> showsFrom({required bool isNow}) async {
    hasHost = isNow;
    await emitSignal(
      'org.kde.StatusNotifierWatcher',
      isNow ? 'StatusNotifierHostRegistered' : 'StatusNotifierHostUnregistered',
    );
  }

  @override
  Future<DBusMethodResponse> getProperty(String interface, String name) async =>
      switch (hasHost) {
        final has? when name == 'IsStatusNotifierHostRegistered' =>
          DBusGetPropertyResponse(DBusBoolean(has)),
        _ => DBusMethodErrorResponse.unknownProperty(),
      };

  @override
  Future<DBusMethodResponse> handleMethodCall(DBusMethodCall call) async {
    if (call.name != 'RegisterStatusNotifierItem') {
      return DBusMethodErrorResponse.unknownMethod();
    }
    item = (call.sender!, (call.values.single as DBusString).value);
    return DBusMethodSuccessResponse();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DBusServer server;
  late DBusAddress address;
  late DBusClient app;
  late Directory folder;
  late LinuxBackground background;
  late List<(String, Object?)> window;
  late int quits;

  const texts = (open: 'Open Halkyon', quit: 'Quit');

  setUp(() async {
    server = DBusServer();
    address = await server.listenAddress(
      DBusAddress.unix(dir: Directory.systemTemp),
    );
    app = DBusClient(address);
    folder = await Directory.systemTemp.createTemp('hk');
    window = [];
    quits = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(RunnerBackground.channel, (call) async {
          window.add((call.method, call.arguments));
          return null;
        });
    background = LinuxBackground(
      bus: app,
      icons: [
        (size: 1, argb: Uint8List.fromList([255, 1, 2, 3])),
      ],
      running: RunningApp(p.join(folder.path, 'window.sock')),
      login: LoginStart(
        file: File(p.join(folder.path, 'autostart', 'hk.desktop')),
        command: 'hk --hidden',
      ),
      quit: () => quits++,
    );
  });
  tearDown(() async {
    await background.leave();
    await app.close();
    await server.close();
    await folder.delete(recursive: true);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(RunnerBackground.channel, null);
  });

  Future<(_Watcher, DBusClient)> startTopBar() async {
    final watcher = _Watcher();
    final shell = DBusClient(address);
    await shell.requestName('org.kde.StatusNotifierWatcher');
    await shell.registerObject(watcher);
    return (watcher, shell);
  }

  /// Chooses the entry [id] of the icon's menu, as the top bar does.
  Future<void> choose(DBusClient shell, String owner, int id) =>
      DBusRemoteObject(
        shell,
        name: owner,
        path: DBusObjectPath('/MenuBar'),
      ).callMethod('com.canonical.dbusmenu', 'Event', [
        DBusInt32(id),
        const DBusString('clicked'),
        const DBusVariant(DBusInt32(0)),
        const DBusUint32(0),
      ]);

  test('without a top bar for icons the window goes on quitting', () async {
    await background.stay(texts);
    expect(background.hasIcon.value, isFalse);
    expect(window, [('stays', false)]);
  });

  test('with one, closing hides, and its menu opens and quits', () async {
    final (watcher, shell) = await startTopBar();
    await background.stay(texts);
    expect(background.hasIcon.value, isTrue);
    expect(window, [('stays', true)]);

    final (owner, path) = watcher.item!;
    final icon = await DBusRemoteObject(
      shell,
      name: owner,
      path: DBusObjectPath(path),
    ).getProperty('org.kde.StatusNotifierItem', 'IconPixmap');
    expect(
      ((icon as DBusArray).children.single as DBusStruct).children.last,
      DBusArray.byte([255, 1, 2, 3]),
    );

    window.clear();
    await choose(shell, owner, 1);
    await eventually(() => window.contains(('open', null)));
    await choose(shell, owner, 2);
    await eventually(() => quits == 1);
    await shell.close();
  });

  test('follows the top bar as it goes and comes', () async {
    await background.stay(texts);
    final (watcher, shell) = await startTopBar();
    // It takes its name first, and knows its method a moment later.
    await eventually(() => watcher.item != null);
    await eventually(() => background.hasIcon.value);
    expect(window.last, ('stays', true));

    await shell.close();
    await eventually(() => !background.hasIcon.value);
    expect(window.last, ('stays', false));
  });

  test(
    'a watcher with no top bar behind it is none, until one comes',
    () async {
      final (watcher, shell) = await startTopBar();
      watcher.hasHost = false;
      await background.stay(texts);
      expect(background.hasIcon.value, isFalse);
      expect(window, [('stays', false)]);

      await watcher.showsFrom(isNow: true);
      await eventually(() => background.hasIcon.value);
      await watcher.showsFrom(isNow: false);
      await eventually(() => !background.hasIcon.value);
      await shell.close();
    },
  );

  test('left, closing quits again and the icon is gone', () async {
    final (watcher, shell) = await startTopBar();
    await background.stay(texts);
    await background.leave();
    expect(window.last, ('stays', false));
    final (owner, path) = watcher.item!;
    expect(
      await DBusRemoteObject(
        shell,
        name: owner,
        path: DBusObjectPath(path),
      ).getProperty('org.kde.StatusNotifierItem', 'Status'),
      const DBusString('Passive'),
    );
    await shell.close();
  });

  test('a second one started shows the window', () async {
    await background.stay(texts);
    window.clear();
    final second = RunningApp(p.join(folder.path, 'window.sock'));
    expect(await second.show(), isTrue);
    await eventually(() => window.contains(('open', null)));
  });

  test('starts at login as asked', () async {
    expect(await background.startsAtLogin(), isFalse);
    expect(await background.startAtLogin(starts: true), isTrue);
    expect(await background.startsAtLogin(), isTrue);
  });
}
