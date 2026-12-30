import 'dart:developer';
import 'dart:io';

import 'package:path/path.dart' as p;

/// The argument the app is started with as the person signs in to their
/// computer: without its window, which its icon opens. The runners know it
/// too.
const hiddenArgument = '--hidden';

/// The desktop file that starts the app as the person signs in to a Linux
/// desktop, in the folder the desktop (or snapd, for the snap) looks in.
class const LoginStart({
  required final File file,

  /// What the file runs.
  required final String command,
}) {
  /// The app's, run from [executable] with [environment]. For the snap its
  /// name must be the `autostart` of snapcraft.yaml, snapd looks for it below
  /// `current/.config`, and it puts the snap's command in place of the
  /// file's, keeping the arguments (checked in its source on 2026-12-30).
  static LoginStart? of(
    Map<String, String> environment, {
    required String executable,
  }) {
    if (environment case {
      'SNAP_NAME': 'halkyon',
      'SNAP_USER_DATA': final folder,
    }) {
      return LoginStart(
        file: File(p.join(folder, '.config', 'autostart', 'halkyon.desktop')),
        command: 'halkyon $hiddenArgument',
      );
    }
    final config = switch (environment) {
      {'XDG_CONFIG_HOME': final folder} when p.isAbsolute(folder) => folder,
      {'HOME': final home} => p.join(home, '.config'),
      _ => null,
    };
    return config == null
        ? null
        : LoginStart(
            file: File(
              p.join(config, 'autostart', 'one.halky.halkyon.desktop'),
            ),
            command: '${_quoted(executable)} $hiddenArgument',
          );
  }

  /// [argument] as the `Exec` key takes it: quoted, with what is special
  /// inside quotes escaped, twice for the backslash, which every value of a
  /// desktop file escapes besides, and field codes doubled.
  static String _quoted(String argument) {
    final escaped = argument
        .replaceAllMapped(RegExp(r'["`$\\]'), (found) => '\\${found[0]}')
        .replaceAll(r'\', r'\\')
        .replaceAll('%', '%%');
    return '"$escaped"';
  }

  /// Whether the app starts so.
  bool get isOn => file.existsSync();

  /// Writes the file, or takes it away; whether that was done.
  Future<bool> switchTo({required bool isOn}) async {
    try {
      if (isOn) {
        await file.parent.create(recursive: true);
        await file.writeAsString('''
[Desktop Entry]
Type=Application
Name=Halkyon
Exec=$command
Terminal=false
''');
      } else if (this.isOn) {
        await file.delete();
      }
      return true;
    } on FileSystemException catch (error) {
      log('Starting at login not kept: $error', name: 'halkyon.background');
      return false;
    }
  }
}
