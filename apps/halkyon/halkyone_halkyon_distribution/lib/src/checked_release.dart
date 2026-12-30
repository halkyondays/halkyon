import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_halkyon_distribution/src/release_document.dart';
import 'package:halkyone_halkyon_distribution/src/release_license.dart';
import 'package:halkyone_halkyon_distribution/src/release_source.dart';

// What is taken of others' word, and what is refused: the same wherever a
// release arrives, on an instance as on the index.

/// The longest a listing is, and what a release says of itself, in
/// characters.
const maxListingLength = 2 * 1024 * 1024;
const maxAboutLength = 512 * 1024;

/// The most files a release from elsewhere holds, and bytes in all.
const maxReleaseFiles = 200000;
const maxReleaseBytes = 4 * 1024 * 1024 * 1024;

/// The largest document or bundle read.
const maxDocumentBytes = 64 * 1024 * 1024;

Never _unreadable(String detail) =>
    throw SourceException(SourceFailure.unreadable, detail);

/// What [source] says of [address] alone: its releases, or the studyset it is
/// inside of. Throws a [SourceException].
Future<ReleaseListing> listingFrom(
  ReleaseSource source,
  StudysetAddress address,
) async {
  final text = await source.text(address);
  if (text.length > maxListingLength) {
    _unreadable('$address: too long');
  }
  final ReleaseListing listing;
  try {
    listing = ReleaseListing.read(text);
  } on FormatException catch (error) {
    _unreadable('$address: ${error.message}');
  }
  if (listing.address != address) {
    _unreadable('$address: is another');
  }
  if (listing.within case final within?) {
    // An instance speaks for its own studysets alone.
    if (within.host != address.host || within == address) {
      _unreadable('$address: leads nowhere');
    }
    return listing;
  }
  // An instance speaks for its own people alone, and by names that can't
  // pass for something else.
  final (address: author, :name) = listing.author;
  if (!RegExp(
        '^[A-Za-z0-9_.-]{1,100}@${RegExp.escape(address.host)}\$',
      ).hasMatch(author) ||
      name.length > 200 ||
      name.contains(RegExp(r'[\p{C}\n]', unicode: true))) {
    _unreadable('$address: its author');
  }
  if (listing.releases.isEmpty) {
    throw SourceException(SourceFailure.notFound, '$address: no releases');
  }
  return listing;
}

/// As [listingFrom], but for a studyset inside a published one, that one's: a
/// studyset is had whole.
Future<ReleaseListing> wholeListingFrom(
  ReleaseSource source,
  StudysetAddress address,
) async {
  final listing = await listingFrom(source, address);
  final within = listing.within;
  if (within == null) {
    return listing;
  }
  final whole = await listingFrom(source, within);
  return whole.within == null ? whole : _unreadable('$address: leads nowhere');
}

/// What release [version] of [address] holds, with the text it was read from,
/// as [source] has it: only one that may be taken, its files each at most
/// [maxFileBytes]. Where its hash is known, [hash], no other is taken. Throws
/// a [SourceException].
Future<({ReleaseDocument document, String text})> documentFrom(
  ReleaseSource source,
  StudysetAddress address,
  int version, {
  required int maxFileBytes,
  String? hash,
}) async {
  final text = await source.text(address, '/$version');
  final at = '$address v$version';
  final ReleaseDocument document;
  try {
    document = ReleaseDocument.read(text);
  } on FormatException catch (error) {
    _unreadable('$at: ${error.message}');
  }
  final about = document.about;
  if (about.address != address || about.version != version) {
    _unreadable('$at: is another');
  }
  if (hash != null && document.hash != hash) {
    throw SourceException(
      SourceFailure.changed,
      '$at was $hash and is ${document.hash} now.',
    );
  }
  if (!allowsPublishing(about.license)) {
    _unreadable('$at: its licence');
  }
  if (document.aboutText.length > maxAboutLength ||
      document.files.length > maxReleaseFiles ||
      document.files.fold(0, (sum, file) => sum + file.size) >
          maxReleaseBytes ||
      document.media.any((file) => file.size > maxFileBytes)) {
    _unreadable('$at: too large');
  }
  return (document: document, text: text);
}

/// Bundle [number] of [document] as [source] has it, each file checked
/// against its hash. Throws a [SourceException].
Future<Map<String, String>> bundleFrom(
  ReleaseSource source,
  ReleaseDocument document,
  int number,
) async {
  final ReleaseAbout(:address, :version, :license) = document.about;
  final at = '$address v$version, bundle $number';
  final Map<String, String> given;
  try {
    given = readBundle(
      await source.text(address, '/$version/bundles/$number'),
    );
  } on FormatException {
    _unreadable(at);
  }
  final bundle = <String, String>{};
  for (final (:path, size: _, sha256: _) in document.bundle(number)) {
    final json = given[path];
    if (json == null || !document.holds(path, utf8.encode(json))) {
      throw SourceException(SourceFailure.changed, '$at: $path');
    }
    if (!mayBePassedOn(path, json, license)) {
      _unreadable('$at: the licence of $path');
    }
    bundle[path] = json;
  }
  return bundle;
}

/// The file [sha256] of [document], which holds it, as [source] has it.
/// Throws a [SourceException].
Future<Uint8List> fileFrom(
  ReleaseSource source,
  ReleaseDocument document,
  String sha256,
) async {
  final ReleaseAbout(:address, :version) = document.about;
  final path = '$filesFolder$sha256';
  final bytes = await source.get(address, '/$version/$path');
  if (!document.holds(path, bytes)) {
    throw SourceException(
      SourceFailure.changed,
      '$address v$version: $path',
    );
  }
  return bytes;
}

/// Whether a release under [license] may hold [json] at [path]: a studyset
/// in it with a licence of its own has one that allows passing it on, and
/// the published one's is the release's, as each instance has it before a
/// studyset is published.
bool mayBePassedOn(String path, String json, String license) {
  if (path != 'studyset.json' && !path.endsWith('/studyset.json')) {
    return true;
  }
  try {
    final own = switch (jsonDecode(json)) {
      {'payload': {'license': final String own}} => own.trim(),
      _ => '',
    };
    return path == 'studyset.json'
        ? own.toUpperCase() == license.trim().toUpperCase()
        : own.isEmpty || allowsPublishing(own);
  } on FormatException {
    return false;
  }
}
