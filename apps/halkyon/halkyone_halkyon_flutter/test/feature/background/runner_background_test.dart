import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/background/data/runner_background.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  test('hears of an icon the taskbar takes later, or loses', () async {
    messenger.setMockMethodCallHandler(
      RunnerBackground.channel,
      (call) async => call.method == 'stay' ? false : null,
    );
    addTearDown(
      () => messenger.setMockMethodCallHandler(RunnerBackground.channel, null),
    );
    final background = RunnerBackground();
    await background.stay((open: 'Open', quit: 'Quit'));
    expect(background.hasIcon.value, isFalse);
    for (final shows in [true, false]) {
      await messenger.handlePlatformMessage(
        RunnerBackground.channel.name,
        const StandardMethodCodec().encodeMethodCall(
          MethodCall('icon', shows),
        ),
        (_) {},
      );
      expect(background.hasIcon.value, shows);
    }
  });
}
