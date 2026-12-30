import 'dart:typed_data';

import 'package:halkyone_halkyon_distribution/halkyone_halkyon_distribution.dart';

/// What the operator of an index says, by environment variables.
final class const IndexSettings({
  /// The domain it is reached at, which its signatures name.
  required final String host,

  /// What its key pair follows from, secret.
  required final Uint8List seed,
  required final String folder,
  required final int port,
  required final int maxBytes,
  required final int maxFileBytes,
}) {
  /// Reads [environment]. Throws a [FormatException] for one set wrongly, so
  /// that it doesn't start.
  factory from(Map<String, String> environment) {
    String text(String name) => (environment[name] ?? '').trim();
    int number(String name, int otherwise) {
      final value = text(name);
      final number = value.isEmpty ? otherwise : int.tryParse(value);
      return number == null || number <= 0
          ? throw FormatException('$name is "$value": it is a number above 0.')
          : number;
    }

    final host = text('INDEX_DOMAIN').toLowerCase();
    if (StudysetAddress.tryParse('$host/s/any')?.host != host) {
      throw FormatException('INDEX_DOMAIN is "$host": it is a domain.');
    }
    final key = text('INDEX_KEY');
    if (!RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(key)) {
      // Never said, as it is secret.
      throw const FormatException(
        'INDEX_KEY is 64 hexadecimal digits: openssl rand -hex 32',
      );
    }
    return IndexSettings(
      host: host,
      seed: Uint8List.fromList([
        for (var i = 0; i < 64; i += 2)
          int.parse(key.substring(i, i + 2), radix: 16),
      ]),
      folder: switch (text('INDEX_FOLDER')) {
        '' => '/data',
        final folder => folder,
      },
      port: number('INDEX_PORT', 8080),
      maxBytes: number('INDEX_MAX_GB', 50) * 1024 * 1024 * 1024,
      maxFileBytes: number('INDEX_FILE_MAX_MB', 100) * 1024 * 1024,
    );
  }
}
