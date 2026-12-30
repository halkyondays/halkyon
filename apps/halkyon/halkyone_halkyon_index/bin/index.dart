import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:halkyone_federation/halkyone_federation.dart';
import 'package:halkyone_halkyon_distribution/halkyone_halkyon_distribution.dart';
import 'package:halkyone_halkyon_index/halkyone_halkyon_index.dart';

const _usage = '''
An index of studysets published on Halkyon's instances.

  index                 runs it
  index key             prints what instances trust it by (STUDYSET_SUMS)
  index block <what>    takes a domain, or a studyset's address, out of it
  index unblock <what>  lets it in again
  index blocked         lists what is blocked

INDEX_DOMAIN, INDEX_KEY and the other settings: the README.''';

Never _fail(String message) {
  stderr.writeln(message);
  exit(64);
}

Future<void> main(List<String> arguments) async {
  final IndexSettings settings;
  try {
    settings = IndexSettings.from(Platform.environment);
  } on FormatException catch (error) {
    _fail(error.message);
  }
  final keys = await Ed25519KeyPair.fromSeed(settings.seed);
  final blocked = BlockList(File('${settings.folder}/blocked.txt'));
  switch (arguments) {
    case []:
      await _run(settings, keys);
    case ['key']:
      stdout.writeln('${IndexKey(settings.host, keys.multikey)}');
    case ['blocked']:
      blocked.lines.forEach(stdout.writeln);
    case [final command && ('block' || 'unblock'), final what]:
      final line = BlockList.lineOf(what);
      if (line == null) {
        _fail('"$what" is neither a domain nor the address of a studyset.');
      }
      await blocked.change(line, isBlocked: command == 'block');
      stdout.writeln(
        command == 'block'
            ? '$line is blocked. What is kept of it goes within a minute.'
            : '$line is let in again.',
      );
    default:
      _fail(_usage);
  }
}

Future<void> _run(IndexSettings settings, Ed25519KeyPair keys) async {
  void log(String message) =>
      stdout.writeln('${DateTime.now().toUtc().toIso8601String()} $message');
  final transport = SafeTransport(
    userAgent: 'halkyon-index (+https://${settings.host})',
    timeout: const Duration(minutes: 2),
    maxAnswerBytes: max(maxDocumentBytes, settings.maxFileBytes),
  );
  final index = StudysetIndex(
    folder: Directory(settings.folder),
    host: settings.host,
    transport: transport,
    maxBytes: settings.maxBytes,
    maxFileBytes: settings.maxFileBytes,
    log: log,
  );
  await index.load();
  final server = IndexServer(index, keys, log: log);
  final http = await server.serve(settings.port);
  log('${index.length} studysets, port ${http.port}, trusted by ${server.key}');

  Future<void> logged(Future<void> Function() action) async {
    try {
      await action();
    } on Object catch (error, st) {
      log('Failed: $error\n$st');
    }
  }

  // How much there is, and what an operator blocked while it didn't run.
  unawaited(logged(index.tidy));
  var isRefreshing = false;
  final minutely = Timer.periodic(const Duration(minutes: 1), (_) async {
    if (isRefreshing) {
      return;
    }
    isRefreshing = true;
    await logged(index.forgetBlocked);
    await logged(index.refreshDue);
    isRefreshing = false;
  });
  final daily = Timer.periodic(
    const Duration(days: 1),
    (_) => unawaited(logged(index.tidy)),
  );

  final stopped = Completer<void>();
  void stop(ProcessSignal _) => stopped.isCompleted ? null : stopped.complete();
  final signals = [
    ProcessSignal.sigint.watch().listen(stop),
    // Windows has none.
    if (!Platform.isWindows) ProcessSignal.sigterm.watch().listen(stop),
  ];
  await stopped.future;
  minutely.cancel();
  daily.cancel();
  await http.close(force: true);
  transport.close();
  for (final signal in signals) {
    await signal.cancel();
  }
}
