import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/background/data/login_start.dart';
import 'package:halkyone_halkyon_flutter/src/feature/background/data/running_app.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory folder;
  setUp(() async => folder = await Directory.systemTemp.createTemp('hk'));
  tearDown(() => folder.delete(recursive: true));

  group('Starting at login', () {
    test(
      'writes a desktop file where the desktop looks, and takes it away',
      () async {
        final login = LoginStart.of({
          'XDG_CONFIG_HOME': folder.path,
        }, executable: '/opt/halkyon/halkyon')!;
        expect(login.isOn, isFalse);
        expect(await login.switchTo(isOn: true), isTrue);
        expect(login.isOn, isTrue);
        expect(
          login.file.path,
          p.join(folder.path, 'autostart', 'one.halky.halkyon.desktop'),
        );
        expect(
          await login.file.readAsString(),
          contains('\nExec="/opt/halkyon/halkyon" --hidden\n'),
        );
        expect(await login.switchTo(isOn: false), isTrue);
        expect(login.isOn, isFalse);
        expect(await login.switchTo(isOn: false), isTrue);
      },
    );

    test("the snap's is where snapd looks, under the name its recipe "
        'gives', () async {
      final login = LoginStart.of({
        'SNAP_NAME': 'halkyon',
        'SNAP_USER_DATA': folder.path,
        'HOME': '/home/ada',
      }, executable: '/snap/halkyon/7/bin/halkyone_halkyon_flutter')!;
      expect(login.command, 'halkyon --hidden');
      expect(
        login.file.path,
        p.join(folder.path, '.config', 'autostart', 'halkyon.desktop'),
      );
      expect(
        await File('../snap/snapcraft.yaml').readAsString(),
        contains('\n    autostart: ${p.basename(login.file.path)}\n'),
      );
    });

    test('a path with special characters stays one argument', () {
      String of(String executable) =>
          LoginStart.of({'HOME': '/home/ada'}, executable: executable)!.command;
      expect(of('/home/ada/My Apps/hk'), '"/home/ada/My Apps/hk" --hidden');
      expect(of(r'/a$b'), r'"/a\\$b" --hidden');
      expect(of('/100%/hk'), '"/100%%/hk" --hidden');
    });

    test('nowhere to write it, it is not offered', () {
      expect(LoginStart.of({}, executable: '/hk'), isNull);
    });
  });

  // Between processes in fact; over a Unix socket, which Dart's on Windows
  // are not sure to have.
  group('A second one started', () {
    RunningApp running() => RunningApp(p.join(folder.path, 'window.sock'));

    test('has the running one show its window', () async {
      final asked = StreamController<void>();
      final first = running();
      expect(await running().show(), isFalse);
      await first.listen(() async => asked.add(null));
      expect(await running().show(), isTrue);
      await asked.stream.first.timeout(const Duration(seconds: 5));

      await first.close();
      expect(await running().show(), isFalse);
    });

    test('takes the place of one that ended without a word', () async {
      final path = p.join(folder.path, 'window.sock');
      await File(path).writeAsString('');
      expect(await running().show(), isFalse);
      final next = running();
      await next.listen(() async {});
      expect(await running().show(), isTrue);
      await next.close();
    });
  });
}
