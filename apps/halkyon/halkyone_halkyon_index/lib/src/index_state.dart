import 'dart:convert';
import 'dart:io';

import 'package:halkyone_halkyon_distribution/halkyone_halkyon_distribution.dart';

/// What the index knows of one studyset, in `studyset.json` beside what it
/// keeps of its releases.
final class IndexState(
  final StudysetAddress address, {

  /// When its instance was asked last, and when it last answered, in UTC.
  required var DateTime checkedAt,
  required var DateTime answeredAt,
}) {
  /// Reads [text]; throws a [FormatException] for anything else.
  factory read(String text) {
    if (jsonDecode(text)
        case {
              'format': releaseFormat,
              'address': final String address,
              'checkedAt': final String checkedAt,
              'answeredAt': final String answeredAt,
              'hashes': final Map<String, Object?> hashes,
            } &&
            final Map<String, Object?> json) {
      if (StudysetAddress.tryParse(address) case final at?) {
        final state =
            IndexState(
                at,
                checkedAt: DateTime.parse(checkedAt),
                answeredAt: DateTime.parse(answeredAt),
              )
              ..goneAt = switch (json['goneAt']) {
                final String goneAt => DateTime.parse(goneAt),
                _ => null,
              }
              ..listing = switch (json['listing']) {
                final Map<String, Object?> listing => ReleaseListing.read(
                  jsonEncode(listing),
                ),
                _ => null,
              }
              ..latest = switch (json['latest']) {
                {'about': final String about, 'seenAt': final String seenAt} =>
                  (
                    about: ReleaseAbout.read(about),
                    seenAt: DateTime.parse(seenAt),
                  ),
                _ => null,
              };
        for (final MapEntry(:key, :value) in hashes.entries) {
          state.hashes[int.parse(key)] = value! as String;
        }
        return state;
      }
    }
    throw const FormatException('Not what is known of a studyset');
  }

  /// Its releases, as its instance said last; null once an operator removed
  /// it.
  ReleaseListing? listing;

  /// When its instance no longer gave it out, in UTC; null while it does.
  DateTime? goneAt;

  /// The hash of each version, as it was first fetched: kept for good, and
  /// never changed.
  final hashes = <int, String>{};

  /// What its newest release that could be taken says of itself, and when it
  /// was first seen here; null for none.
  ({ReleaseAbout about, DateTime seenAt})? latest;

  /// Its JSON.
  String get text => jsonEncode({
    'format': releaseFormat,
    'address': '$address',
    'checkedAt': checkedAt.toUtc().toIso8601String(),
    'answeredAt': answeredAt.toUtc().toIso8601String(),
    'goneAt': ?goneAt?.toUtc().toIso8601String(),
    'listing': ?listing?.toJson(),
    'hashes': {
      for (final MapEntry(:key, :value) in hashes.entries) '$key': value,
    },
    if (latest case (:final about, :final seenAt))
      'latest': {
        'about': about.text,
        'seenAt': seenAt.toUtc().toIso8601String(),
      },
  });
}

/// What an operator doesn't want in the index: a domain, with everything
/// below it, or one studyset's address, a line each in [file], which may
/// change while the index runs.
final class BlockList(final File file) {
  DateTime? _readAt;
  var _lines = const <String>{};

  /// The domains and addresses blocked now.
  Set<String> get lines {
    final stat = file.statSync();
    if (stat.type == FileSystemEntityType.notFound) {
      _readAt = null;
      return _lines = const {};
    }
    if (stat.modified != _readAt) {
      _readAt = stat.modified;
      _lines = {
        for (final line in file.readAsLinesSync())
          if (line.trim().isNotEmpty) line.trim().toLowerCase(),
      };
    }
    return _lines;
  }

  /// Whether [address] is blocked, by itself or with its domain, by [lines] as
  /// they were read already, or are now.
  bool holds(StudysetAddress address, [Set<String>? lines]) {
    final blocked = lines ?? this.lines;
    if (blocked.isEmpty) {
      return false;
    }
    final labels = address.host.split('.');
    return blocked.contains('$address') ||
        [
          for (var i = 0; i < labels.length; i++) labels.skip(i).join('.'),
        ].any(blocked.contains);
  }

  /// The domain or address [text] names, as a line of the list; null for
  /// neither.
  static String? lineOf(String text) {
    final given = text.trim().toLowerCase();
    if (StudysetAddress.tryParse(given) case final address?) {
      return '$address';
    }
    return StudysetAddress.tryParse('$given/s/any')?.host == given
        ? given
        : null;
  }

  /// Blocks [line], or no longer.
  Future<void> change(String line, {required bool isBlocked}) async {
    final changed = {...lines};
    if (isBlocked) {
      changed.add(line);
    } else {
      changed.remove(line);
    }
    await writeWhole(
      file,
      utf8.encode(
        [for (final each in changed.toList()..sort()) '$each\n'].join(),
      ),
    );
    // Written twice within a file system's second, it would look unchanged.
    _readAt = null;
  }
}
