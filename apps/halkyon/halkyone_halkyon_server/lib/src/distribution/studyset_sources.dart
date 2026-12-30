import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_federation_server/federation.dart';
import 'package:halkyone_federation_server/halkyone_federation_server.dart'
    show FederationBlockedDomain;
import 'package:halkyone_halkyon_server/src/distribution/release_document.dart';
import 'package:halkyone_halkyon_server/src/distribution/release_serving.dart';
import 'package:serverpod/serverpod.dart';

/// Where this instance gets studysets published on others, as its operator
/// says (`STUDYSET_SOURCES`), each asked in turn: other instances' domains
/// that keep releases, and `direct`, the instance a studyset is published
/// on. Like Go's `GOPROXY` (ADR 0065, D8).
final class StudysetSources {
  const StudysetSources(this.hosts);

  /// What [value] says: `off`, or a list with commas; `direct` for none
  /// (unset or empty, as Compose passes an unset variable). Throws a
  /// [StateError] for anything else, so a server set wrongly doesn't start.
  factory StudysetSources.from(String? value) {
    final text = (value ?? '').trim().toLowerCase();
    if (text == 'off') {
      return const StudysetSources([]);
    }
    final hosts = text.isEmpty
        ? const [direct]
        : [for (final each in text.split(',')) each.trim()];
    for (final host in hosts) {
      if (host != direct &&
          StudysetAddress.tryParse('$host/s/any')?.host != host) {
        throw StateError(
          'STUDYSET_SOURCES is "$value": it is "off", or domains and '
          '"direct", with commas.',
        );
      }
    }
    return StudysetSources(hosts);
  }

  /// Those of [pod].
  factory StudysetSources.of(Serverpod pod) =>
      _onPod[pod] ??= StudysetSources.from(
        Platform.environment['STUDYSET_SOURCES'],
      );

  /// The studyset's own instance, among [hosts].
  static const direct = 'direct';

  /// Whom to ask, in turn; none to fetch nothing.
  final List<String> hosts;

  /// Puts [sources] in place of the operator's on [pod]: tests do.
  static void use(Serverpod pod, StudysetSources sources) =>
      _onPod[pod] = sources;

  static final _onPod = Expando<StudysetSources>('Studyset sources');
}

/// Why a source gave nothing.
enum SourceFailure {
  /// None has it, or none gives it out.
  notFound,

  /// None that may have it answers now.
  unavailable,

  /// What it gave isn't what was asked for.
  unreadable,
}

/// No source gave what was asked for.
final class SourceException implements Exception {
  const SourceException(this.failure, [this.detail = '']);

  final SourceFailure failure;
  final String detail;

  @override
  String toString() => 'SourceException: ${failure.name} $detail';
}

/// Asks the sources of [StudysetSources], over HTTPS and at public addresses
/// alone ([SafeTransport]), saying nothing of who here wants it.
final class SourceClient {
  SourceClient._(this._transport);

  /// [pod]'s.
  factory SourceClient.of(Serverpod pod) => _onPod[pod] ??= SourceClient._(
    SafeTransport(
      userAgent: 'halkyon (+https://${hostHere(pod)})',
      timeout: const Duration(minutes: 2),
      maxAnswerBytes: max(
        maxDocumentBytes,
        HalkyonBase.of(pod).files?.maxBytes ?? 0,
      ),
    ),
  );

  /// Has [pod] reach others by [transport]: tests do.
  static void use(Serverpod pod, FederationTransport transport) =>
      _onPod[pod] = SourceClient._(transport);

  static final _onPod = Expando<SourceClient>('Source client');

  /// The largest document or bundle read.
  static const maxDocumentBytes = 64 * 1024 * 1024;

  final FederationTransport _transport;

  /// What the first source having it answers for [path] of the studyset at
  /// [address]. The next is asked where one hasn't got it or doesn't answer,
  /// never where it gave something else. Throws a [SourceException].
  Future<Uint8List> get(
    Session session,
    StudysetAddress address, [
    String path = '',
  ]) async {
    var failure = const SourceException(SourceFailure.notFound);
    for (final source in StudysetSources.of(session.serverpod).hosts) {
      final host = source == StudysetSources.direct ? address.host : source;
      final uri = Uri.parse('https://$host/$releasesPath/$address$path');
      if (await _isBlocked(session, {uri, address.page})) {
        continue;
      }
      final HttpAnswer answer;
      try {
        answer = await _transport.send(HttpMessage(method: 'GET', uri: uri));
      } on TransportException catch (error) {
        if (!error.isRefused) {
          failure = SourceException(
            SourceFailure.unavailable,
            '$uri: ${error.message}',
          );
        }
        continue;
      }
      switch (answer.status) {
        case 200:
          return answer.body;
        case 403 || 451:
          // Kept from it on purpose: the next isn't asked behind its back.
          throw SourceException(
            SourceFailure.notFound,
            '$uri: ${answer.status}',
          );
        case 408 || 429 || >= 500:
          failure = SourceException(
            SourceFailure.unavailable,
            '$uri: ${answer.status}',
          );
        default:
      }
    }
    throw failure;
  }

  /// As [get], a document's text.
  Future<String> text(
    Session session,
    StudysetAddress address, [
    String path = '',
  ]) async {
    final body = await get(session, address, path);
    try {
      return utf8.decode(body);
    } on FormatException {
      throw SourceException(SourceFailure.unreadable, '$address$path');
    }
  }

  /// Whether an operator blocked one of [uris] (`federationOperator.block`).
  static Future<bool> _isBlocked(Session session, Set<Uri> uris) async =>
      // SELECT count(*) FROM "halkyone_federation_blocked_domain"
      //   WHERE "domain" IN (…)
      await FederationBlockedDomain.db.count(
        session,
        where: (t) => t.domain.inSet({
          for (final uri in uris) ...blockableNames(uri),
        }),
      ) >
      0;
}
