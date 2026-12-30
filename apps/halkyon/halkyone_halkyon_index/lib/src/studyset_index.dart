import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:halkyone_federation/halkyone_federation.dart';
import 'package:halkyone_halkyon_distribution/halkyone_halkyon_distribution.dart';
import 'package:halkyone_halkyon_index/src/index_state.dart';
import 'package:halkyone_halkyon_index/src/studyset_search.dart';

/// How long a studyset's releases are taken as its instance said last, for
/// whoever asks.
const listingLifetime = Duration(minutes: 1);

/// How often the index asks by itself: for one given out, and for one that no
/// longer is, which may come back.
const refreshedEvery = Duration(days: 1);
const goneRefreshedEvery = Duration(days: 7);

/// How long a studyset whose instance doesn't answer is still found.
const foundUnansweredFor = Duration(days: 30);

/// The index is asked for more than it does at once; [retryAfter] says when to
/// ask again.
final class const IndexBusyException(final Duration retryAfter)
    implements Exception;

/// An operator doesn't want the studyset asked for in the index.
final class const BlockedException() implements Exception;

/// The index: studysets of instances, each fetched from its own as somebody
/// asks for it, and kept in [folder].
///
/// A release is the author's instance's word alone, never that of whoever asks
/// for it: the hash a version is first fetched with is its hash for good.
/// What an instance no longer gives out isn't found or listed here either, but
/// a version somebody has stays to be had, as copies of it are (ADR 0065,
/// D10). Only an operator removes one ([BlockList], [forgetBlocked]).
final class StudysetIndex({
  required final Directory folder,

  /// The index's own domain, which has no studysets.
  required final String host,
  required FederationTransport transport,

  /// The most its releases take up, about, before those nobody asked for the
  /// longest go; and the largest file taken.
  final int maxBytes = 50 * 1024 * 1024 * 1024,
  final int maxFileBytes = 100 * 1024 * 1024,

  /// How many requests to instances run at once, and how many of them to one
  /// domain, which may take its time.
  final int maxFetches = 16,
  final int maxFetchesPerDomain = 4,

  /// How long an instance has to say what releases there are, or what is in
  /// one.
  final Duration patience = const Duration(seconds: 20),

  /// The most studysets of one domain, each of which takes up memory for good.
  final int maxPerDomain = 20000,
  SenderLimit newPerDomain = const SenderLimit(burst: 500, perMinute: 30),
  void Function(String message)? log,
}) {
  final BlockList blocked = BlockList(File('${folder.path}/blocked.txt'));

  final void Function(String message) _log = log ?? ((_) {});
  final RateLimiter _newPerDomain = RateLimiter(newPerDomain);
  final _direct = DirectSource(transport);
  late final ReleaseSource _source = _Source(_direct, this);

  /// What is known of each, but for what is only in its file.
  final _known = <StudysetAddress, _Entry>{};

  /// Addresses that led nowhere, or into another studyset, for a while.
  final _elsewhere = <StudysetAddress, _Miss>{};

  final _turns = <StudysetAddress, Future<void>>{};
  var _fetches = 0;
  final _fetchesOf = <String, int>{};

  /// How many are known of each domain.
  final _countOf = <String, int>{};
  var _bytes = 0;
  Future<void>? _tidying;

  /// How many studysets are known.
  int get length => _known.length;

  Directory _folderOf(StudysetAddress address) =>
      Directory('${folder.path}/studysets/${address.host}/${address.name}');

  File _stateFile(StudysetAddress address) =>
      File('${_folderOf(address).path}/studyset.json');

  KeptStudyset _keptOf(StudysetAddress address) => KeptStudyset(
    _folderOf(address),
    onWritten: (bytes) {
      _bytes += bytes;
      if (_bytes > maxBytes) {
        unawaited(tidy());
      }
    },
  );

  /// Reads what is in [folder]: once, before anything is asked.
  Future<void> load() async {
    final studysets = Directory('${folder.path}/studysets');
    if (!studysets.existsSync()) {
      return;
    }
    await for (final instance in studysets.list()) {
      if (instance is! Directory) {
        continue;
      }
      await for (final studyset in instance.list()) {
        final file = File('${studyset.path}/studyset.json');
        if (!file.existsSync()) {
          continue;
        }
        try {
          _remember(IndexState.read(await file.readAsString()));
        } on FormatException catch (error) {
          _log('${file.path} was left out: ${error.message}');
        }
      }
    }
  }

  void _remember(IndexState state) {
    if (!_known.containsKey(state.address)) {
      _countOf.update(
        _domainOf(state.address.host),
        (count) => count + 1,
        ifAbsent: () => 1,
      );
    }
    _known[state.address] = _Entry.of(state);
  }

  Future<IndexState?> _stateOf(StudysetAddress address) async =>
      _known.containsKey(address)
      ? IndexState.read(await _stateFile(address).readAsString())
      : null;

  Future<void> _save(IndexState state) async {
    await writeWhole(_stateFile(state.address), utf8.encode(state.text));
    _remember(state);
  }

  /// Runs [action] once those before it for [address] are done: each reads
  /// what is known and writes it back.
  Future<T> _inTurn<T>(
    StudysetAddress address,
    Future<T> Function() action,
  ) async {
    final before = _turns[address];
    final done = Completer<void>();
    _turns[address] = done.future;
    try {
      await before;
      return await action();
    } finally {
      done.complete();
      if (_turns[address] == done.future) {
        final _ = _turns.remove(address);
      }
    }
  }

  void _refuseBlocked(StudysetAddress address) {
    if (blocked.holds(address)) {
      throw const BlockedException();
    }
  }

  /// The releases of [address], or the studyset it is inside of, as its
  /// instance says them now, or said last where it doesn't answer. Throws a
  /// [SourceException], a [BlockedException] or an [IndexBusyException].
  Future<ReleaseListing> listing(StudysetAddress address) async {
    _refuseBlocked(address);
    final state = await _current(address, atMost: listingLifetime);
    if (state == null) {
      if (_elsewhere[address]?.within case final within?) {
        return ReleaseListing(address: address, within: within);
      }
    } else if (state.listing case final listing? when state.goneAt == null) {
      return listing;
    }
    throw SourceException(SourceFailure.notFound, '$address is gone');
  }

  /// What is known of [address], asked of its instance unless that was at most
  /// [atMost] ago; null for a studyset inside another.
  Future<IndexState?> _current(
    StudysetAddress address, {
    required Duration atMost,
  }) async {
    final now = clock.now().toUtc();
    bool isRecent(DateTime then) => now.difference(then) < atMost;
    bool isAnswered() =>
        isRecent(_elsewhere[address]?.at ?? DateTime.utc(0)) ||
        isRecent(_known[address]?.checkedAt ?? DateTime.utc(0));
    Future<IndexState?> answer() async {
      if (_elsewhere[address] case final miss? when isRecent(miss.at)) {
        return miss.error == null ? null : throw miss.error!;
      }
      return await _stateOf(address);
    }

    if (isAnswered()) {
      return await answer();
    }
    return await _inTurn(address, () async {
      // Somebody may have asked in the meantime.
      if (isAnswered()) {
        return await answer();
      }
      if (!_known.containsKey(address)) {
        final domain = _domainOf(address.host);
        if ((_countOf[domain] ?? 0) >= maxPerDomain) {
          if (_newPerDomain.isWorthReporting(domain)) {
            _log('$domain has $maxPerDomain studysets: no more are taken.');
          }
          throw const IndexBusyException(refreshedEvery);
        }
        final wait = _newPerDomain.take(domain);
        if (wait != null) {
          throw IndexBusyException(wait);
        }
      }
      return await _refresh(address);
    });
  }

  /// The domain [host] is counted under: whoever has one has every name below
  /// it. Below `co.uk` and its like everybody has their own; those of a
  /// service that gives names away (`duckdns.org`) count together, as anyone
  /// has as many there as they like.
  static String _domainOf(String host) {
    final labels = host.split('.');
    final count = labels.length;
    final own =
        count > 2 &&
            labels.last.length == 2 &&
            _shared.contains(labels[count - 2])
        ? 3
        : 2;
    return labels.skip(count > own ? count - own : 0).join('.');
  }

  /// What countries call the parts of theirs that everybody registers in.
  static const _shared = {
    ...{'ac', 'co', 'com', 'edu', 'go', 'gov', 'mil', 'ne', 'net', 'or'},
    ...{'org', 'sch'},
  };

  void _miss(StudysetAddress address, _Miss miss) {
    _elsewhere
      ..remove(address)
      ..[address] = miss;
    if (_elsewhere.length > 10000) {
      _elsewhere.remove(_elsewhere.keys.first);
    }
  }

  /// Asks the instance of [address], in its turn.
  Future<IndexState?> _refresh(StudysetAddress address) async {
    final now = clock.now().toUtc();
    final known = await _stateOf(address);
    final ReleaseListing listing;
    try {
      listing = await listingFrom(_source, address);
    } on SourceException catch (error) {
      if (known == null) {
        _miss(address, _Miss(now, error: error));
        rethrow;
      }
      known.checkedAt = now;
      switch (error.failure) {
        case SourceFailure.notFound:
          known
            ..answeredAt = now
            ..goneAt ??= now;
        case SourceFailure.unavailable ||
            SourceFailure.unreadable ||
            SourceFailure.changed:
          _log('$address: $error');
      }
      await _save(known);
      return known;
    }
    if (listing.within case final within?) {
      if (known != null) {
        // Published by itself once, and in another now.
        await _save(
          known
            ..checkedAt = now
            ..answeredAt = now
            ..goneAt ??= now,
        );
      }
      _miss(address, _Miss(now, within: within));
      return null;
    }
    final _ = _elsewhere.remove(address);
    final state =
        (known ?? IndexState(address, checkedAt: now, answeredAt: now))
          ..listing = listing
          ..checkedAt = now
          ..answeredAt = now
          ..goneAt = null;
    final newest = listing.releases.first.version;
    if (state.latest?.about.version != newest) {
      try {
        final document = await _pin(state, newest);
        state.latest = (about: document.about, seenAt: now);
      } on SourceException catch (error) {
        _log('$address v$newest: $error');
        // One of which nothing could be taken yet isn't in the index.
        if (state.latest == null) {
          _miss(address, _Miss(now, error: error));
          rethrow;
        }
      }
    }
    await _save(state);
    return state;
  }

  /// What release [version] of [state]'s studyset holds, as kept or as its
  /// instance gives it: pinned by its hash the first time, for good. Doesn't
  /// save [state].
  Future<ReleaseDocument> _pin(IndexState state, int version) async {
    final kept = _keptOf(state.address);
    final hash = state.hashes[version];
    if (hash != null) {
      if (await kept.document(version, hash) case final document?) {
        return document;
      }
    }
    final (:document, :text) = await documentFrom(
      _source,
      state.address,
      version,
      maxFileBytes: maxFileBytes,
      hash: hash,
    );
    state.hashes[version] = document.hash;
    await kept.keep(version, text);
    return document;
  }

  /// What release [version] of [address] holds. Throws as [listing].
  Future<ReleaseDocument> document(StudysetAddress address, int version) async {
    _refuseBlocked(address);
    var state = await _stateOf(address);
    if (state?.hashes[version] case final hash?) {
      if (await _keptOf(address).document(version, hash) case final kept?) {
        await _used(address, version);
        return kept;
      }
    } else {
      bool lists() =>
          state?.listing?.releases.any((each) => each.version == version) ??
          false;
      if (!lists()) {
        state = await _current(address, atMost: listingLifetime);
      }
      if (!lists()) {
        throw SourceException(SourceFailure.notFound, '$address v$version');
      }
    }
    return await _inTurn(address, () async {
      final state = (await _stateOf(address))!;
      final isNew = !state.hashes.containsKey(version);
      final document = await _pin(state, version);
      if (isNew) {
        await _save(state);
      }
      return document;
    });
  }

  /// Notes that a release is needed, once a day: what nobody needs goes first.
  Future<void> _used(StudysetAddress address, int version) async {
    final file = File('${_folderOf(address).path}/$version/contents.json');
    final now = clock.now();
    if (now.difference(file.lastModifiedSync()) > refreshedEvery) {
      await file.setLastModified(now);
    }
  }

  /// Bundle [number] of release [version] of [address]; null past the last.
  /// Throws as [listing].
  Future<Map<String, String>?> bundle(
    StudysetAddress address,
    int version,
    int number,
  ) async {
    final document = await this.document(address, version);
    return number < 0 || document.bundle(number).isEmpty
        ? null
        : await _keptOf(address).bundle(document, number, _source);
  }

  /// The file [sha256] of release [version] of [address]; null where it has
  /// none. Throws as [listing].
  Future<Uint8List?> file(
    StudysetAddress address,
    int version,
    String sha256,
  ) async {
    final document = await this.document(address, version);
    return document.fileAt('$filesFolder$sha256') == null
        ? null
        : await _keptOf(address).file(document, sha256, _source);
  }

  /// The hash of release [version] of [address], for good. Throws as
  /// [listing].
  Future<String> hash(StudysetAddress address, int version) async {
    _refuseBlocked(address);
    return (await _stateOf(address))?.hashes[version] ??
        (await document(address, version)).hash;
  }

  /// The studysets answering [query]: those given out by instances that
  /// answered lately.
  SearchPage search(StudysetQuery query) {
    final now = clock.now().toUtc();
    final lines = blocked.lines;
    return searchAmong([
      for (final MapEntry(key: address, value: entry) in _known.entries)
        if (entry.found case final found?
            when now.difference(entry.answeredAt) < foundUnansweredFor &&
                !blocked.holds(address, lines))
          found,
    ], query);
  }

  /// Asks the instances of those not asked about for a while, at most
  /// [atMost], the longest ago first.
  Future<void> refreshDue({int atMost = 200}) async {
    final now = clock.now().toUtc();
    final lines = blocked.lines;
    final due = [
      for (final MapEntry(key: address, value: entry) in _known.entries)
        if (now.difference(entry.checkedAt) >
                (entry.isGone ? goneRefreshedEvery : refreshedEvery) &&
            !blocked.holds(address, lines))
          (address, entry.checkedAt),
    ]..sort((a, b) => a.$2.compareTo(b.$2));
    final waiting = due.take(atMost).iterator;
    Future<void> work() async {
      while (waiting.moveNext()) {
        final (address, _) = waiting.current;
        try {
          await _inTurn(address, () => _refresh(address));
        } on SourceException {
          // Logged, and asked again.
        } on IndexBusyException catch (busy) {
          // This one is due the next time too; those after it now.
          await Future<void>.delayed(busy.retryAfter);
        } on FileSystemException catch (error) {
          _log('$address: $error');
        }
      }
    }

    await Future.wait([for (var i = 0; i < 4; i++) work()]);
  }

  /// Deletes what is kept of blocked studysets, but for their hashes.
  Future<void> forgetBlocked() async {
    final lines = blocked.lines;
    for (final address in _known.keys.toList()) {
      if (!blocked.holds(address, lines) || !_known[address]!.isKept) {
        continue;
      }
      await _inTurn(address, () async {
        final state = (await _stateOf(address))!
          ..listing = null
          ..latest = null;
        await _keptOf(address).prune(const {});
        await _save(state);
      });
    }
  }

  /// Deletes what an operator blocked, and, where the index takes up more
  /// than [maxBytes], the releases nobody asked for the longest: those that
  /// can be fetched again first. What is known of a studyset stays.
  Future<void> tidy() => _tidying ??= _tidy().whenComplete(() {
    _tidying = null;
  });

  Future<void> _tidy() async {
    await forgetBlocked();
    var total = 0;
    final kept =
        <({_Entry entry, StudysetAddress address, int bytes, DateTime at})>[];
    for (final MapEntry(key: address, value: entry)
        in _known.entries.toList()) {
      var bytes = 0;
      var at = DateTime.fromMillisecondsSinceEpoch(0);
      final folder = _folderOf(address);
      if (folder.existsSync()) {
        await for (final file in folder.list(recursive: true)) {
          if (file is! File) {
            continue;
          }
          final stat = file.statSync();
          bytes += stat.size;
          if (file.uri.pathSegments.last == 'contents.json' &&
              stat.modified.isAfter(at)) {
            at = stat.modified;
          }
        }
      }
      total += bytes;
      kept.add((entry: entry, address: address, bytes: bytes, at: at));
    }
    if (total > maxBytes) {
      kept.sort(
        (a, b) => a.entry.isGone != b.entry.isGone
            ? (a.entry.isGone ? 1 : -1)
            : a.at.compareTo(b.at),
      );
      for (final (entry: _, :address, :bytes, at: _) in kept) {
        // Some room, so that it isn't tidied for every file from here on.
        if (total <= maxBytes * 0.9) {
          break;
        }
        await _inTurn(address, () => _keptOf(address).prune(const {}));
        total -= bytes;
      }
      _log('The index was full: the releases least asked for went.');
    }
    _bytes = total;
  }
}

/// What the index knows of a studyset without opening its file.
final class _Entry.of(IndexState state) {
  final DateTime checkedAt = state.checkedAt;
  final DateTime answeredAt = state.answeredAt;
  final bool isGone = state.goneAt != null;

  /// Whether more than its hashes is.
  final bool isKept = state.listing != null;

  final FoundStudyset? found = state.goneAt != null
      ? null
      : switch ((state.latest, state.listing)) {
          ((:final about, :final seenAt), final listing?) => FoundStudyset(
            about: _brief(about),
            author: listing.author,
            seenAt: seenAt,
          ),
          _ => null,
        };

  /// What a search shows and finds by, without what may be long.
  static ReleaseAbout _brief(ReleaseAbout about) {
    String short(String text) =>
        text.length <= 1000 ? text : String.fromCharCodes(text.runes.take(500));
    String? maybe(String? text) => text == null ? null : short(text);
    return ReleaseAbout(
      address: about.address,
      version: about.version,
      releasedAt: about.releasedAt,
      notes: '',
      title: short(about.title),
      license: short(about.license),
      counts: about.counts,
      secondaryTitle: maybe(about.secondaryTitle),
      frontLanguage: maybe(about.frontLanguage),
      backLanguage: maybe(about.backLanguage),
    );
  }
}

/// An address that led nowhere at [at], for [error], or [within] another
/// studyset.
final class const _Miss(
  final DateTime at, {
  final SourceException? error,
  final StudysetAddress? within,
});

/// The instances, as the index asks them: so many at once, of one domain and
/// in all, and never itself.
final class const _Source(
  final DirectSource _direct,
  final StudysetIndex _index,
) implements ReleaseSource {
  @override
  Future<Uint8List> get(StudysetAddress address, [String path = '']) async {
    if (address.host == _index.host) {
      throw SourceException(SourceFailure.notFound, '$address');
    }
    final domain = StudysetIndex._domainOf(address.host);
    final ofDomain = _index._fetchesOf[domain] ?? 0;
    if (_index._fetches >= _index.maxFetches ||
        ofDomain >= _index.maxFetchesPerDomain) {
      throw const IndexBusyException(Duration(seconds: 5));
    }
    _index._fetches++;
    _index._fetchesOf[domain] = ofDomain + 1;
    try {
      final answer = _direct.get(address, path);
      // Only a file may take longer.
      return await (path.contains('/$filesFolder')
          ? answer
          : answer.timeout(
              _index.patience,
              onTimeout: () => throw SourceException(
                SourceFailure.unavailable,
                '$address$path took too long',
              ),
            ));
    } finally {
      _index._fetches--;
      final left = _index._fetchesOf[domain]! - 1;
      if (left == 0) {
        final _ = _index._fetchesOf.remove(domain);
      } else {
        _index._fetchesOf[domain] = left;
      }
    }
  }
}
