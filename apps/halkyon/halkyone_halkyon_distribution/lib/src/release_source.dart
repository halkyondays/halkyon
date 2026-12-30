import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_federation/halkyone_federation.dart';
import 'package:halkyone_halkyon_distribution/src/release_document.dart';

/// Why nothing was had.
enum SourceFailure() {
  /// None has it, or none gives it out.
  notFound,

  /// None that may have it answers now.
  unavailable,

  /// What was given isn't what was asked for, or nothing to be taken: too
  /// large, contradicting itself, or under a licence that doesn't allow
  /// passing it on.
  unreadable,

  /// It holds something else than its hash says.
  changed,
}

/// What was asked for can't be had.
final class const SourceException(
  final SourceFailure failure, [
  final String detail = '',

  /// Whether it is kept from the asker on purpose, so that nobody else is to
  /// be asked behind its back.
  final bool isFinal = false,
]) implements Exception {
  @override
  String toString() => 'SourceException: ${failure.name} $detail';
}

/// Whoever answers for releases, the author's instance or another.
abstract interface class ReleaseSource() {
  /// The answer to [path] below [address] (`release_document.dart`). Throws a
  /// [SourceException].
  Future<Uint8List> get(StudysetAddress address, [String path = '']);
}

/// As [ReleaseSource.get], a document's text.
extension ReleaseTexts on ReleaseSource {
  Future<String> text(StudysetAddress address, [String path = '']) async {
    final body = await get(address, path);
    try {
      return utf8.decode(body);
    } on FormatException {
      throw SourceException(SourceFailure.unreadable, '$address$path');
    }
  }
}

/// The instance each studyset is published on, asked over [transport].
final class const DirectSource(final FederationTransport transport)
    implements ReleaseSource {
  @override
  Future<Uint8List> get(StudysetAddress address, [String path = '']) =>
      askForRelease(transport, address.host, address, path);
}

/// What [host] answers for [path] of the studyset at [address], saying
/// nothing of who wants it. Throws a [SourceException].
Future<Uint8List> askForRelease(
  FederationTransport transport,
  String host,
  StudysetAddress address, [
  String path = '',
]) =>
    askHost(transport, Uri.parse('https://$host/$releasesPath/$address$path'));

/// The answer at [uri]. Throws a [SourceException] for anything but `200`.
Future<Uint8List> askHost(FederationTransport transport, Uri uri) async {
  final HttpAnswer answer;
  try {
    answer = await transport.send(HttpMessage(method: 'GET', uri: uri));
  } on TransportException catch (error) {
    throw SourceException(
      error.isRefused ? SourceFailure.notFound : SourceFailure.unavailable,
      '$uri: ${error.message}',
    );
  }
  return switch (answer.status) {
    200 => answer.body,
    403 || 451 => throw SourceException(
      SourceFailure.notFound,
      '$uri: ${answer.status}',
      true,
    ),
    408 || 429 || >= 500 => throw SourceException(
      SourceFailure.unavailable,
      '$uri: ${answer.status}',
    ),
    _ => throw SourceException(
      SourceFailure.notFound,
      '$uri: ${answer.status}',
    ),
  };
}
