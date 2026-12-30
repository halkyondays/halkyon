import 'package:equatable/equatable.dart';

/// Something new for the person, which a notification tells (ADR 0054,
/// D13).
final class const News({
  /// Names what it is in, the same every time it is read.
  required final String key,

  /// What changes as something new happens there.
  required final String mark,
  required final String title,
  required final String body,

  /// Where in the app it is read.
  required final String path,
}) with Equatable {
  /// The system's notification's ID: the same in every run, so that a later
  /// one takes its place. FNV-1a, as Dart's own hashes may change with it.
  int get id {
    var hash = 0x811c9dc5;
    for (final unit in key.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    return hash & 0x7fffffff;
  }

  @override
  List<Object?> get props => [key, mark, title, body, path];
}
