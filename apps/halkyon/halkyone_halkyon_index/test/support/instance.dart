import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:halkyone_federation/halkyone_federation.dart';
import 'package:halkyone_halkyon_distribution/halkyone_halkyon_distribution.dart';

/// An instance at [host] with one studyset of Emi's, `nihongo-ab23`.
final class Instance(final String host, {String name = 'nihongo-ab23'}) {
  final address = StudysetAddress(host, name);

  final _releases =
      <int, ({ReleaseDocument document, Map<String, List<int>> files})>{};

  /// What it answers in place of the truth, by the path below the address.
  final instead = <String, HttpAnswer>{};

  /// Every path asked for below the address.
  final asked = <String>[];

  /// The studyset it is inside of; null for none.
  StudysetAddress? within;

  ({String address, String name}) author = (address: 'emi@$host', name: 'Emi');

  /// Whether it gives the studyset out.
  bool isPublic = true;

  void release(
    int version, {
    String title = 'Nihongo',
    String card = 'one',
    List<String> files = const [],
    String license = 'CC-BY-4.0',
    DateTime? releasedAt,
    String? front,
    int notes = 0,
  }) {
    final held = {
      'studyset.json': utf8.encode(
        jsonEncode({
          'payload': {'title': title, 'license': license},
        }),
      ),
      'cards/a.json': utf8.encode('{"back": "$card"}'),
      for (final file in files)
        'files/${sha256.convert(utf8.encode(file))}': utf8.encode(file),
    };
    _releases[version] = (
      document: ReleaseDocument.of(
        ReleaseAbout(
          address: address,
          version: version,
          releasedAt: releasedAt ?? DateTime.utc(2026, 12, version),
          notes: '',
          title: title,
          license: license,
          frontLanguage: front,
          counts: (studysets: 1, cards: 1, notes: notes, paths: 0, pdfs: 0),
        ),
        [
          for (final MapEntry(:key, :value) in held.entries)
            (
              path: key,
              size: value.length,
              sha256: '${sha256.convert(value)}',
            ),
        ],
      ),
      files: held,
    );
  }

  String hashOf(int version) => _releases[version]!.document.hash;

  static HttpAnswer json(Object? json) =>
      HttpAnswer.json(json, contentType: 'application/json');

  Future<HttpAnswer> answer(HttpMessage request) async {
    final base = '/$releasesPath/$address';
    if (!isPublic || !request.uri.path.startsWith(base)) {
      return HttpAnswer(404);
    }
    final path = request.uri.path.substring(base.length);
    asked.add(path);
    if (instead[path] case final answer?) {
      return answer;
    }
    final segments = path.split('/').skip(1).toList();
    if (segments.isEmpty) {
      return json(
        ReleaseListing(
          address: address,
          within: within,
          author: author,
          releases: [
            for (final MapEntry(:key, :value)
                in _releases.entries.toList().reversed)
              ListedRelease(
                version: key,
                releasedAt: value.document.about.releasedAt,
                license: value.document.about.license,
                counts: value.document.about.counts,
              ),
          ],
        ).toJson(),
      );
    }
    final release = _releases[int.parse(segments.first)];
    if (release == null) {
      return HttpAnswer(404);
    }
    return switch (segments.sublist(1)) {
      [] => json(release.document.toJson()),
      ['bundles', final number] => HttpAnswer(
        200,
        body: utf8.encode(
          bundleOf({
            for (final file in release.document.bundle(int.parse(number)))
              file.path: utf8.decode(release.files[file.path]!),
          }),
        ),
      ),
      ['files', final hash] => HttpAnswer(
        200,
        body: Uint8List.fromList(release.files['files/$hash']!),
      ),
      _ => HttpAnswer(404),
    };
  }
}
