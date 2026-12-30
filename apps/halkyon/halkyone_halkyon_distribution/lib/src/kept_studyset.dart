import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:halkyone_halkyon_distribution/src/checked_release.dart';
import 'package:halkyone_halkyon_distribution/src/release_document.dart';
import 'package:halkyone_halkyon_distribution/src/release_source.dart';

/// The releases of one studyset as they are kept in [folder], part by part
/// as somebody asks: `<version>/contents.json` (its [ReleaseDocument]) and
/// `<version>/bundles/<n>.json`, and in `files/`, by their hashes, the files
/// its releases' content names, each once whatever number of them it is in.
///
/// Nothing is kept unchecked, and what is asked for by several at once is
/// fetched once. What is deleted meanwhile is fetched again.
final class const KeptStudyset(
  final Directory folder, {

  /// Told how many bytes each file written has.
  final void Function(int bytes)? onWritten,
}) {
  File _contents(int version) => File('${folder.path}/$version/contents.json');

  File _file(String sha256) => File('${folder.path}/files/$sha256');

  /// What release [version] holds, if what is kept is the one of [hash]; null
  /// for none.
  Future<ReleaseDocument?> document(int version, String hash) async {
    final file = _contents(version);
    if (!file.existsSync()) {
      return null;
    }
    if (_lastRead.remove(hash) case final document?) {
      return _lastRead[hash] = document;
    }
    final text = await _kept(file, (file) => file.readAsString());
    if (text == null) {
      return null;
    }
    try {
      final document = ReleaseDocument.read(text);
      if (document.hash != hash) {
        return null;
      }
      if (_lastRead.length >= 16) {
        _lastRead.remove(_lastRead.keys.first);
      }
      return _lastRead[hash] = document;
    } on FormatException {
      return null;
    }
  }

  /// Keeps [text], a document read and checked, as what [version] holds.
  Future<void> keep(int version, String text) =>
      _write(_contents(version), utf8.encode(text));

  /// Bundle [number] of [document], which it has, from [source] where it
  /// isn't kept. Throws a [SourceException].
  Future<Map<String, String>> bundle(
    ReleaseDocument document,
    int number,
    ReleaseSource source,
  ) async {
    final file = File(
      '${folder.path}/${document.about.version}/bundles/$number.json',
    );
    if (await _kept(file, (file) => file.readAsString()) case final text?) {
      return readBundle(text);
    }
    return await _once(file, () async {
      final bundle = await bundleFrom(source, document, number);
      await _write(file, utf8.encode(bundleOf(bundle)));
      return bundle;
    });
  }

  /// The file [sha256] of [document], which has it, from [source] where it
  /// isn't kept. Throws a [SourceException].
  Future<Uint8List> file(
    ReleaseDocument document,
    String sha256,
    ReleaseSource source,
  ) async {
    final file = _file(sha256);
    if (await _kept(file, (file) => file.readAsBytes()) case final bytes?) {
      return bytes;
    }
    return await _once(file, () async {
      final bytes = await fileFrom(source, document, sha256);
      await _write(file, bytes);
      return bytes;
    });
  }

  /// The versions something is kept of.
  List<int> get versions => [
    if (folder.existsSync())
      for (final each in folder.listSync().whereType<Directory>())
        ?int.tryParse(_nameOf(each)),
  ];

  /// Deletes what is kept of every version not among [wanted], and the files
  /// none left names; returns how many versions went.
  Future<int> prune(Set<int> wanted) async {
    var pruned = 0;
    final named = <String>{};
    for (final version in versions) {
      if (!wanted.contains(version)) {
        await Directory('${folder.path}/$version').delete(recursive: true);
        pruned++;
        continue;
      }
      try {
        final text = await _contents(version).readAsString();
        for (final file in ReleaseDocument.read(text).media) {
          named.add(file.sha256);
        }
      } on FileSystemException {
        // Nothing kept of it names a file.
      } on FormatException {
        // Likewise.
      }
    }
    final files = Directory('${folder.path}/files');
    if (pruned > 0 && files.existsSync()) {
      for (final file in files.listSync().whereType<File>()) {
        final name = file.uri.pathSegments.last;
        if (!named.contains(name) && !_isBeingWritten(file, name)) {
          await file.delete();
        }
      }
      if (files.listSync().isEmpty) {
        await files.delete();
      }
    }
    return pruned;
  }

  /// Deletes all of it.
  Future<void> delete() async {
    if (folder.existsSync()) {
      await folder.delete(recursive: true);
    }
  }

  /// Keeps [bytes] as [file], or not where its folder is deleted meanwhile:
  /// who asked is given them all the same.
  Future<void> _write(File file, List<int> bytes) async {
    try {
      await writeWhole(file, bytes);
    } on PathNotFoundException {
      return;
    }
    onWritten?.call(bytes.length);
  }

  /// What [read] gives of [file]; null where it isn't kept.
  static Future<T?> _kept<T extends Object>(
    File file,
    Future<T> Function(File file) read,
  ) async {
    try {
      return await read(file);
    } on PathNotFoundException {
      return null;
    }
  }

  /// Whether [file], named [name], is one [writeWhole] hasn't finished, not
  /// one left from a server that stopped meanwhile.
  static bool _isBeingWritten(File file, String name) =>
      name.contains('.') &&
      DateTime.now().difference(file.statSync().modified) <
          const Duration(hours: 1);
}

String _nameOf(Directory folder) =>
    folder.uri.pathSegments.lastWhere((segment) => segment.isNotEmpty);

/// The documents read last, by hash: an app adding a studyset asks for each of
/// its files, thousands maybe, and every time what the release holds.
final _lastRead = <String, ReleaseDocument>{};

var _writes = 0;

/// Writes [bytes] to [file] whole or not at all.
Future<void> writeWhole(File file, List<int> bytes) async {
  await file.parent.create(recursive: true);
  final written = File('${file.path}.${pid}_${_writes++}');
  await written.writeAsBytes(bytes, flush: true);
  await written.rename(file.path);
}

final _fetching = <String, Future<Object>>{};

/// What [fetch] gives, for everyone asking for [file] meanwhile: an app whose
/// connection timed out asks again.
Future<T> _once<T extends Object>(File file, Future<T> Function() fetch) async {
  if (_fetching[file.path] case final running?) {
    return await running as T;
  }
  final running = fetch();
  _fetching[file.path] = running;
  try {
    return await running;
  } finally {
    final _ = _fetching.remove(file.path);
  }
}
