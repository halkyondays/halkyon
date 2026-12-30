import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_federation_server/federation.dart';
import 'package:halkyone_federation_server/halkyone_federation_server.dart'
    show FederationBlockedDomain;
import 'package:halkyone_halkyon_distribution/halkyone_halkyon_distribution.dart';
import 'package:halkyone_halkyon_server/src/distribution/release_serving.dart';
import 'package:serverpod/serverpod.dart';

/// Where this instance gets studysets published on others, as its operator
/// says (`STUDYSET_SOURCES`), each asked in turn: domains that keep releases,
/// such as an index, and `direct`, the instance a studyset is published on,
/// like Go's `GOPROXY` (ADR 0065, D8). And the index whose word on their
/// hashes it takes (`STUDYSET_SUMS`), like Go's `GOSUMDB`; and how much of what
/// it got it keeps (`STUDYSET_KEPT_MAX_GB`).
final class StudysetSources {
  const StudysetSources(
    this.hosts, {
    this.sums,
    this.maxKeptBytes = defaultMaxKeptBytes,
  });

  /// What [value] says: `off`, or a list with commas; `direct` for none
  /// (unset or empty, as Compose passes an unset variable). And [sums]: an
  /// index with its key, `index.example+z6Mk…`; `off` or none for nobody.
  /// And [keptGb]: whole gigabytes above 0, [defaultMaxKeptBytes] for none.
  /// Throws a [StateError] for anything else, so a server set wrongly doesn't
  /// start.
  factory StudysetSources.from(String? value, {String? sums, String? keptGb}) {
    final text = (value ?? '').trim().toLowerCase();
    final hosts = switch (text) {
      'off' => const <String>[],
      '' => const [direct],
      _ => [for (final each in text.split(',')) each.trim()],
    };
    for (final host in hosts) {
      if (host != direct &&
          StudysetAddress.tryParse('$host/s/any')?.host != host) {
        throw StateError(
          'STUDYSET_SOURCES is "$value": it is "off", or domains and '
          '"direct", with commas.',
        );
      }
    }
    final kept = (keptGb ?? '').trim();
    final gigabytes = int.tryParse(kept);
    if (kept.isNotEmpty && (gigabytes == null || gigabytes < 1)) {
      throw StateError(
        'STUDYSET_KEPT_MAX_GB is "$keptGb": it is a whole number above 0.',
      );
    }
    final index = (sums ?? '').trim();
    try {
      return StudysetSources(
        hosts,
        sums: index.isEmpty || index.toLowerCase() == 'off'
            ? null
            : IndexKey.parse(index),
        maxKeptBytes: gigabytes == null
            ? defaultMaxKeptBytes
            : gigabytes * _gigabyte,
      );
    } on FormatException {
      throw StateError(
        'STUDYSET_SUMS is "$sums": it is "off", or an index with its key, as '
        'its /key says it.',
      );
    }
  }

  /// Those of [pod].
  factory StudysetSources.of(Serverpod pod) =>
      _onPod[pod] ??= StudysetSources.from(
        Platform.environment['STUDYSET_SOURCES'],
        sums: Platform.environment['STUDYSET_SUMS'],
        keptGb: Platform.environment['STUDYSET_KEPT_MAX_GB'],
      );

  /// The studyset's own instance, among [hosts].
  static const direct = 'direct';

  /// Whom to ask, in turn; none to fetch nothing.
  final List<String> hosts;

  /// The index that vouches for hashes; null for none.
  final IndexKey? sums;

  /// The most the releases kept take up, about, before those nobody needed the
  /// longest go: each is fetched again when somebody needs it.
  final int maxKeptBytes;

  /// More than twice the largest release there is (`maxReleaseBytes`).
  static const defaultMaxKeptBytes = 10 * _gigabyte;

  static const _gigabyte = 1024 * 1024 * 1024;

  /// The indexes among them, which are told of what is released here.
  Set<String> get indexes => {
    for (final host in hosts)
      if (host != direct) host,
    if (sums case final sums?) sums.host,
  };

  /// The index that is searched for studysets of other instances: the first
  /// named; null for none, and where nothing is got from others.
  String? get searched => hosts.isEmpty
      ? null
      : hosts.where((host) => host != direct).firstOrNull ?? sums?.host;

  /// Puts [sources] in place of the operator's on [pod]: tests do.
  static void use(Serverpod pod, StudysetSources sources) =>
      _onPod[pod] = sources;

  static final _onPod = Expando<StudysetSources>('Studyset sources');
}

/// Reaches the sources of [StudysetSources], over HTTPS and at public
/// addresses alone ([SafeTransport]), saying nothing of who here wants what.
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

  final FederationTransport _transport;

  /// The sources, for [session].
  ReleaseSource on(Session session) => _Sources(session, _transport);

  /// The hash the index named by `STUDYSET_SUMS` vouches for release
  /// [version] of [address] by; null where none is named, or it can't say
  /// now.
  Future<String?> sum(
    Session session,
    StudysetAddress address,
    int version,
  ) async {
    final index = StudysetSources.of(session.serverpod).sums;
    if (index == null) {
      return null;
    }
    try {
      return await sumFrom(_transport, index, address, version);
    } on SourceException catch (error) {
      session.log(
        'Not vouched for: $error',
        level: error.failure == SourceFailure.unreadable
            ? LogLevel.warning
            : LogLevel.debug,
      );
      return null;
    }
  }

  /// What the index [StudysetSources.searched] finds for [query]
  /// (`searchIndex`), but for what is of servers an operator blocked; throws
  /// a [SourceException].
  Future<({List<ListedStudyset> studysets, int? next})> search(
    Session session,
    String index,
    Map<String, String> query, {
    required int offset,
  }) async {
    final found = await searchIndex(_transport, index, query, offset: offset);
    final blocked = {
      // SELECT … FROM "halkyone_federation_blocked_domain"
      for (final each in await FederationBlockedDomain.db.find(session))
        each.domain,
    };
    return (
      studysets: [
        for (final studyset in found.studysets)
          if (!blockableNames(studyset.address.page).any(blocked.contains))
            studyset,
      ],
      next: found.next,
    );
  }

  /// What another instance answers at [uri], unless an operator blocked it.
  /// Throws a [SourceException].
  Future<Uint8List> ask(Session session, Uri uri) async =>
      await _isBlocked(session, {uri})
      ? throw SourceException(SourceFailure.notFound, '$uri: blocked')
      : await askHost(_transport, uri);

  /// Has the indexes look at [address] anew, published here: they ask this
  /// instance what it has of it now, and so find it, or that it is gone.
  Future<void> tellIndexes(Session session, StudysetAddress address) async {
    for (final host in StudysetSources.of(session.serverpod).indexes) {
      try {
        await askForRelease(_transport, host, address);
      } on SourceException catch (error) {
        // It looks again by itself, daily.
        session.log('$host: $error', level: LogLevel.debug);
      }
    }
  }
}

/// Asks each of the operator's sources in turn: the next where one hasn't
/// got it or doesn't answer, never where it gave something else.
final class _Sources implements ReleaseSource {
  const _Sources(this._session, this._transport);

  final Session _session;
  final FederationTransport _transport;

  @override
  Future<Uint8List> get(StudysetAddress address, [String path = '']) async {
    var failure = SourceException(SourceFailure.notFound, '$address$path');
    for (final source in StudysetSources.of(_session.serverpod).hosts) {
      final host = source == StudysetSources.direct ? address.host : source;
      if (await _isBlocked(_session, {
        Uri.parse('https://$host'),
        address.page,
      })) {
        continue;
      }
      try {
        return await askForRelease(_transport, host, address, path);
      } on SourceException catch (error) {
        if (error.isFinal) {
          rethrow;
        }
        if (error.failure == SourceFailure.unavailable) {
          failure = error;
        }
      }
    }
    throw failure;
  }
}

/// Whether an operator blocked one of [uris] (`federationOperator.block`).
Future<bool> _isBlocked(Session session, Set<Uri> uris) async =>
    // SELECT count(*) FROM "halkyone_federation_blocked_domain"
    //   WHERE "domain" IN (…)
    await FederationBlockedDomain.db.count(
      session,
      where: (t) => t.domain.inSet({
        for (final uri in uris) ...blockableNames(uri),
      }),
    ) >
    0;
