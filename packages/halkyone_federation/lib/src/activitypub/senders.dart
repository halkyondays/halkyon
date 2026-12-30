import 'package:clock/clock.dart';
import 'package:halkyone_federation/src/activitypub/documents.dart';
import 'package:halkyone_federation/src/activitypub/federation_client.dart';
import 'package:halkyone_federation/src/activitypub/remote_actors.dart';
import 'package:halkyone_federation/src/net/http_message.dart';
import 'package:halkyone_federation/src/net/sender_limit.dart';
import 'package:halkyone_federation/src/signatures/http_signature.dart';
import 'package:halkyone_federation/src/signatures/object_proof.dart';

/// How long an activity that came in is remembered, so that it counts once.
const receivedLifetime = Duration(days: 30);

/// Who is behind a request: proves it by the request's signature, or an
/// activity's own, and holds each server to what it may send.
final class Senders<C>({
  required final RemoteActors<C> _remoteActors,
  required final Duration _signatureWindow,

  /// How much one server may send; null for any amount.
  required SenderLimit? limit,
}) {
  /// What each server sent, counted only once it is proven: anyone may claim
  /// to be another, whose room must not be theirs to use up.
  final RateLimiter? _sent = limit == null ? null : RateLimiter(limit);

  /// How often each server was asked because of what somebody claimed or
  /// said. Whoever claims to be somebody there makes this server ask it, so
  /// without a limit it could be made to flood another.
  final RateLimiter? _asked = limit == null ? null : RateLimiter(limit);

  /// The actor whose key a request named, where the key has an address of
  /// its own.
  final _owners = <Uri, Uri>{};

  static const _maxOwners = 5000;

  /// The signatures of [request] that may be relied on, once they are proven
  /// to be of a key at [server]; or why there is none.
  ({List<HttpSignature> signatures, String? why}) _signatures(
    HttpMessage request, {
    Uri? server,
  }) {
    String? why;
    final signatures = <HttpSignature>[];
    for (final signature in httpSignaturesOf(request)) {
      final keyId = uriOf(signature.keyId);
      if (keyId == null || (server != null && !isSameOrigin(keyId, server))) {
        why ??= 'Signed with a key of another server.';
        continue;
      }
      final refusal = signature.refusal(
        request,
        now: clock.now(),
        window: _signatureWindow,
      );
      if (refusal == null) {
        signatures.add(signature);
      } else {
        why ??= refusal;
      }
    }
    return (signatures: signatures, why: why);
  }

  /// Who sent [activity], which [senderId] says it did; null for an actor
  /// that is gone, telling so. It `isPassedOn` where only what is within it
  /// proves that, so that anyone may have brought it, again and again. Throws
  /// an [Unproven], or a [TooMuch] where its server sent too much.
  Future<({RemoteActor? actor, bool isPassedOn})> ofActivity(
    C context,
    HttpMessage request,
    ApObject activity,
    Uri senderId,
  ) async {
    final (:signatures, :why) = _signatures(request, server: senderId);
    final proofKey = proofKeyOf(activity.json);
    final hasProof = proofKey != null && isSameOrigin(proofKey, senderId);
    if (signatures.isEmpty && !hasProof) {
      throw Unproven(why ?? 'Not signed.');
    }
    // What another passes on is counted apart: anyone may collect what a
    // server published and send it here, over and over.
    final host = authorityOf(senderId);
    final passedOn = '$host, passed on';
    // One without room left is refused before the work of checking keys.
    _check(_sent, signatures.isEmpty ? passedOn : host, isTaken: false);

    /// Whom it counts for where [actor] sent it; null where it didn't.
    Future<String?> provenBy(RemoteActor actor) async {
      if (_isSignedBy(actor, signatures)) {
        return host;
      }
      final key = hasProof ? actor.assertionKey(proofKey) : null;
      return key != null &&
              await isProofValid(
                activity.json,
                publicKey: key,
                now: clock.now(),
                // An older one may have come before, and what it tells of
                // have been deleted since: that is forgotten by then.
                madeAfter: clock.now().subtract(
                  receivedLifetime - const Duration(days: 1),
                ),
              )
          ? passedOn
          : null;
    }

    try {
      final (:actor, :by) = await _proven(context, senderId, provenBy);
      _check(_sent, by, isTaken: true);
      return (actor: actor, isPassedOn: by == passedOn);
    } on FetchException catch (error) {
      if (error.failure == FetchFailure.gone &&
          activity.type == 'Delete' &&
          activity.uri('object') == senderId) {
        // Its own server says so.
        _check(_sent, passedOn, isTaken: true);
        return (actor: null, isPassedOn: false);
      }
      throw Unproven('Its sender cannot be read: $error');
    }
  }

  /// Who asks for something with [request], a GET; null where it is signed
  /// by nobody this server listens to. Throws an [Unproven] or a [TooMuch].
  Future<RemoteActor?> ofRead(C context, HttpMessage request) async {
    final (:signatures, :why) = _signatures(request);
    if (signatures.isEmpty) {
      throw Unproven(why ?? 'Not signed.');
    }
    // One is enough, and more would have this server ask more than one.
    final signature = signatures.first;
    final keyId = Uri.parse(signature.keyId);
    if (!await _remoteActors.mayAsk(context, keyId)) {
      return null;
    }
    try {
      final (:actor, by: _) = await _proven(
        context,
        await _ownerOf(context, keyId),
        (actor) async =>
            _isSignedBy(actor, [signature]) ? authorityOf(keyId) : null,
      );
      return actor;
    } on FetchException catch (error) {
      throw Unproven('Who signed it cannot be read: $error');
    }
  }

  /// The actor who has the key at [keyId]: mostly its address up to the `#`;
  /// a key with an address of its own is asked for its owner.
  Future<Uri> _ownerOf(C context, Uri keyId) async {
    if (keyId.hasFragment) {
      return keyId.removeFragment();
    }
    if (_owners[keyId] case final owner?) {
      return owner;
    }
    mayAskFor(keyId);
    final key = ApObject(await _remoteActors.document(context, keyId));
    final owner = key.uri('owner') ?? key.id;
    if (owner == null || !isSameOrigin(owner, keyId)) {
      throw FetchException(keyId, FetchFailure.refused, 'Is no key');
    }
    if (_owners.length >= _maxOwners) {
      _owners.remove(_owners.keys.first);
    }
    return _owners[keyId] = owner;
  }

  static bool _isSignedBy(
    RemoteActor actor,
    List<HttpSignature> signatures,
  ) => signatures.any((signature) {
    final key = actor.publicKey(signature.keyId);
    return key != null && signature.isBy(key);
  });

  /// The actor at [id], proven by [provenBy], as known or else as its own
  /// server describes it now. Throws an [Unproven], a [TooMuch] or a
  /// [FetchException].
  Future<({RemoteActor actor, String by})> _proven(
    C context,
    Uri id,
    Future<String?> Function(RemoteActor actor) provenBy,
  ) async {
    final cached = await _remoteActors.known(context, id);
    final known = switch (cached) {
      null => null,
      final cached => switch (await provenBy(cached.actor)) {
        null => null,
        final by => (actor: cached.actor, by: by),
      },
    };
    if (known != null && _remoteActors.isFresh(cached!)) {
      await _remoteActors.keep(context, id);
      return known;
    }
    if (known == null && cached != null && _remoteActors.isJustRead(cached)) {
      throw const Unproven('Not signed with a key of its sender.');
    }
    final RemoteActor actor;
    try {
      // The sender isn't known, or its keys may have changed.
      actor = await _remoteActors.read(
        context,
        id,
        beforeAsking: () => mayAskFor(id),
        // Anyone may name an actor: it is kept once it proves to be the
        // sender.
        isKept: false,
      );
    } on TooMuch {
      if (known != null) {
        // Others' claims keep nobody out who is known.
        return known;
      }
      rethrow;
    } on FetchException catch (error) {
      if (known != null && error.failure == FetchFailure.unavailable) {
        return known;
      }
      rethrow;
    }
    final by = await provenBy(actor);
    if (by == null) {
      throw const Unproven('Not signed with a key of its sender.');
    }
    await _remoteActors.keep(context, id);
    return (actor: actor, by: by);
  }

  /// Counts that the server of [uri] is asked because of what somebody sent.
  /// Throws a [TooMuch] where that happened too often.
  void mayAskFor(Uri uri) => _check(_asked, authorityOf(uri), isTaken: true);

  /// Throws a [TooMuch] where [key] has no room in [limiter]; with
  /// [isTaken], counts one more where it has.
  static void _check(
    RateLimiter? limiter,
    String key, {
    required bool isTaken,
  }) {
    final wait = isTaken ? limiter?.take(key) : limiter?.waitFor(key);
    if (wait != null) {
      throw TooMuch(wait, isWorthReporting: limiter!.isWorthReporting(key));
    }
  }
}

/// Nothing proves who sent a request.
final class const Unproven(final String why) implements Exception;

/// A server sent too much, or others claimed too often to be of it.
final class const TooMuch(
  final Duration wait, {

  /// Whether the host's log should say so: not at every request.
  required final bool isWorthReporting,
}) implements Exception {
  /// Tells the other server when to come back.
  HttpAnswer get answer => HttpAnswer(
    429,
    headers: {'retry-after': '${wait.inSeconds + 1}'},
  );
}
