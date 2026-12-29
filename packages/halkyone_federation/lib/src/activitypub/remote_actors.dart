import 'package:clock/clock.dart';
import 'package:halkyone_federation/src/activitypub/addresses.dart';
import 'package:halkyone_federation/src/activitypub/documents.dart';
import 'package:halkyone_federation/src/activitypub/federation_client.dart';
import 'package:halkyone_federation/src/activitypub/identities.dart';
import 'package:halkyone_federation/src/activitypub/store.dart';
import 'package:halkyone_federation/src/net/http_message.dart';

/// The names a block of [uri]'s host goes by: its own and each above it, so
/// that blocking `example.org` blocks `social.example.org` too.
Set<String> blockableNames(Uri uri) {
  final host = uri.host.toLowerCase();
  if (host.contains(':')) {
    return {host};
  }
  final labels = host.split('.')..removeWhere((label) => label.isEmpty);
  return {for (var i = 0; i < labels.length; i++) labels.skip(i).join('.')};
}

/// The actors of other servers, read from them and kept for a while.
final class RemoteActors<C>({
  required final FederationAddresses _addresses,
  required final FederationStore<C> _store,
  required final FederationClient _client,
  required final Identities<C> _identities,
}) {
  /// How long an actor is relied on before it is read again.
  static const lifetime = Duration(days: 1);

  /// How long an actor just read isn't read again, though its key doesn't
  /// fit, nor one that couldn't be read: anyone may send what makes this
  /// server ask.
  static const pause = Duration(minutes: 5);

  static const _maxFailures = 5000;

  final _failures = <Uri, ({FetchException error, DateTime at})>{};

  /// Whether this server asks and tells the one at [uri]: another one, not
  /// blocked.
  Future<bool> mayAsk(C context, Uri uri) async =>
      !isSameOrigin(uri, _addresses.origin) &&
      (await _store.blockedAmong(context, blockableNames(uri))).isEmpty;

  /// The document at [uri], read now.
  Future<Map<String, Object?>> document(C context, Uri uri) async =>
      await _client.document(
        uri,
        signer: await _identities.signer(context, instanceIdentifier),
        mayAsk: (uri) => mayAsk(context, uri),
      );

  /// The actor at [id]: as known, or read now where it isn't, or not any
  /// more. One that can't be read for now is as it was.
  Future<RemoteActor> actor(C context, Uri id) async {
    final cached = await _store.remoteActor(context, id);
    if (cached != null && isFresh(cached)) {
      return cached.actor;
    }
    try {
      return await read(context, id);
    } on FetchException catch (error) {
      if (cached != null && error.failure == FetchFailure.unavailable) {
        return cached.actor;
      }
      rethrow;
    }
  }

  /// Whether [cached] needn't be read again.
  bool isFresh(CachedActor cached) => _age(cached.fetchedAt) < lifetime;

  /// Whether [cached] was read only just now.
  bool isJustRead(CachedActor cached) => _age(cached.fetchedAt) < pause;

  /// The actor at [id], read from its server and kept. Throws a
  /// [FetchException] where it can't be, at once where it couldn't a moment
  /// ago. [beforeAsking] is called where its server is really to be asked,
  /// and may throw to prevent it.
  Future<RemoteActor> read(
    C context,
    Uri id, {
    void Function()? beforeAsking,
  }) async {
    if (_failures[id] case (:final error, :final at) when _age(at) < pause) {
      throw error;
    }
    beforeAsking?.call();
    try {
      final actor = RemoteActor.parse(await document(context, id));
      if (actor == null || actor.id != id) {
        throw FetchException(id, FetchFailure.refused, 'Is no usable actor');
      }
      _failures.remove(id);
      await _store.saveRemoteActor(context, actor, fetchedAt: clock.now());
      return actor;
    } on FetchException catch (error) {
      if (_failures.length >= _maxFailures) {
        _failures.remove(_failures.keys.first);
      }
      _failures[id] = (error: error, at: clock.now());
      rethrow;
    }
  }

  static Duration _age(DateTime moment) => clock.now().difference(moment);
}
