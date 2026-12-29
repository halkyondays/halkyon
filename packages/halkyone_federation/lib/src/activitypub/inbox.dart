import 'package:clock/clock.dart';
import 'package:halkyone_federation/src/activitypub/documents.dart';
import 'package:halkyone_federation/src/activitypub/federation_client.dart';
import 'package:halkyone_federation/src/activitypub/follows.dart';
import 'package:halkyone_federation/src/activitypub/remote_actors.dart';
import 'package:halkyone_federation/src/activitypub/store.dart';
import 'package:halkyone_federation/src/crypto/canonical_json.dart';
import 'package:halkyone_federation/src/net/http_message.dart';
import 'package:halkyone_federation/src/net/sender_limit.dart';
import 'package:halkyone_federation/src/signatures/http_signature.dart';
import 'package:halkyone_federation/src/signatures/object_proof.dart';

/// An activity that came in, its sender proven.
final class const ReceivedActivity({
  /// The activity as it was sent. Of what is within, only [object] may be
  /// taken at its word.
  required final ApObject activity,

  /// The address of who sent it.
  required final Uri senderId,

  /// Who sent it; null only for an actor that is gone, telling so.
  required final RemoteActor? sender,

  /// Whose inbox it came to; null for the shared one.
  required final String? recipient,

  /// What it is about, where it carries that whole and the sender may speak
  /// for it: it is on the sender's own server, and by nobody else. Null
  /// otherwise: then only [objectId] is known, to be read from its own
  /// server (`FederationServer.fetch`).
  required final ApObject? object,
}) {
  /// The address of what it is about; null for none.
  Uri? get objectId => activity.uri('object');

  /// What happened, such as `Create`.
  String get type => activity.type;
}

/// The host's own handling of an activity. What it writes through [context]
/// holds together with the activity's being noted as received; where it
/// throws, the sender is told to try again.
typedef ActivityListener<C> = Future<void> Function(
  C context,
  ReceivedActivity activity,
);

/// Takes in what other servers send.
final class Inbox<C>({
  required final FederationStore<C> _store,
  required final RemoteActors<C> _remoteActors,
  required final Follows<C> _follows,
  required final Map<String, ActivityListener<C>> _listeners,
  required final void Function(C context, String message) _log,
  required final Duration _signatureWindow,

  /// How much one server may send; null for any amount.
  required SenderLimit? limit,
}) {
  /// What each server sent, counted only once it is proven: anyone may claim
  /// to be another, whose room must not be theirs to use up.
  final RateLimiter? _sent = limit == null ? null : RateLimiter(limit);

  /// How often each server was asked for a sender not known yet. Whoever
  /// claims to be somebody there makes this server ask it, so without a
  /// limit it could be made to flood another.
  final RateLimiter? _asked = limit == null ? null : RateLimiter(limit);

  /// What to answer [request] with, which came to the inbox of [recipient],
  /// or to the shared one.
  Future<HttpAnswer> receive(
    C context,
    HttpMessage request, {
    required String? recipient,
  }) async {
    final ApObject activity;
    try {
      activity = ApObject(decodeJsonObject(request.body));
    } on FormatException {
      return HttpAnswer(400);
    }
    final id = activity.id;
    final senderId = activity.uri('actor');
    if (id == null ||
        senderId == null ||
        activity.type.isEmpty ||
        !isSameOrigin(id, senderId)) {
      return HttpAnswer(400);
    }
    // Before anything is asked of the sender's server.
    if (!await _remoteActors.mayAsk(context, senderId)) {
      return HttpAnswer(403);
    }
    final _Sender sender;
    try {
      sender = await _authenticate(context, request, activity, senderId);
    } on _Unproven catch (error) {
      _log(context, 'Refused ${activity.type} from $senderId: ${error.why}');
      return HttpAnswer(401);
    } on _TooMuch catch (error) {
      if (error.isWorthReporting) {
        _log(context, 'Too much from ${authorityOf(senderId)}: told to wait.');
      }
      return HttpAnswer(
        429,
        headers: {'retry-after': '${error.wait.inSeconds + 1}'},
      );
    }

    final received = ReceivedActivity(
      activity: activity,
      senderId: senderId,
      sender: sender.actor,
      recipient: recipient,
      object: _trustedObject(activity, senderId),
    );
    await _store.atomically(context, (context) async {
      final isNew = await _store.addReceived(
        context,
        id,
        inbox: recipient ?? '',
        now: clock.now(),
      );
      if (isNew) {
        await _follows.apply(context, received);
        await _listeners[activity.type]?.call(context, received);
      }
    });
    return HttpAnswer(202);
  }

  /// Who sent [activity], which [senderId] says it did, proven by the
  /// request's signature or the activity's own. Throws an [_Unproven], or a
  /// [_TooMuch] where its server sent too much.
  Future<_Sender> _authenticate(
    C context,
    HttpMessage request,
    ApObject activity,
    Uri senderId,
  ) async {
    String? why;
    final signatures = <HttpSignature>[];
    for (final signature in httpSignaturesOf(request)) {
      final keyId = uriOf(signature.keyId);
      if (keyId == null || !isSameOrigin(keyId, senderId)) {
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
    final proofKey = proofKeyOf(activity.json);
    final hasProof = proofKey != null && isSameOrigin(proofKey, senderId);
    if (signatures.isEmpty && !hasProof) {
      throw _Unproven(why ?? 'Not signed.');
    }
    // What another passes on is counted apart: anyone may collect what a
    // server published and send it here, over and over.
    final host = authorityOf(senderId);
    final passedOn = '$host, passed on';
    // One without room left is refused before the work of checking keys.
    _check(_sent, signatures.isEmpty ? passedOn : host, isTaken: false);

    /// Whom it counts for where [actor] sent it; null where it didn't.
    Future<String?> provenBy(RemoteActor actor) async {
      for (final signature in signatures) {
        final key = actor.publicKey(signature.keyId);
        if (key != null && signature.isBy(key)) {
          return host;
        }
      }
      final key = hasProof ? actor.assertionKey(proofKey) : null;
      return key != null &&
              await isProofValid(
                activity.json,
                publicKey: key,
                now: clock.now(),
              )
          ? passedOn
          : null;
    }

    _Sender counted(RemoteActor? actor, String by) {
      _check(_sent, by, isTaken: true);
      return (actor: actor);
    }

    final cached = await _store.remoteActor(context, senderId);
    final known = cached == null ? null : await provenBy(cached.actor);
    if (known != null && _remoteActors.isFresh(cached!)) {
      return counted(cached.actor, known);
    }
    if (known == null && cached != null && _remoteActors.isJustRead(cached)) {
      throw const _Unproven('Not signed with a key of its sender.');
    }
    final RemoteActor actor;
    try {
      // The sender isn't known, or its keys may have changed.
      actor = await _remoteActors.read(
        context,
        senderId,
        beforeAsking: () => _check(_asked, host, isTaken: true),
      );
    } on _TooMuch {
      if (known != null) {
        // Others' claims keep nobody out who is known.
        return counted(cached!.actor, known);
      }
      rethrow;
    } on FetchException catch (error) {
      if (error.failure == FetchFailure.gone &&
          activity.type == 'Delete' &&
          activity.uri('object') == senderId) {
        // Its own server says so.
        return counted(null, passedOn);
      }
      if (known != null && error.failure == FetchFailure.unavailable) {
        return counted(cached!.actor, known);
      }
      throw _Unproven('Its sender cannot be read: $error');
    }
    final by = await provenBy(actor);
    if (by == null) {
      throw const _Unproven('Not signed with a key of its sender.');
    }
    return counted(actor, by);
  }

  /// Throws a [_TooMuch] where [key] has no room in [limiter]; with
  /// [isTaken], counts one more where it has.
  static void _check(
    RateLimiter? limiter,
    String key, {
    required bool isTaken,
  }) {
    final wait = isTaken ? limiter?.take(key) : limiter?.waitFor(key);
    if (wait != null) {
      throw _TooMuch(wait, isWorthReporting: limiter!.isWorthReporting(key));
    }
  }

  /// The object [activity] carries, where [senderId] may speak for it.
  ApObject? _trustedObject(ApObject activity, Uri senderId) {
    if (activity.objects('object') case [final object]
        when !object.json.containsKey('id') ||
            (object.id != null && isSameOrigin(object.id!, senderId))) {
      final isSendersOwn = ['actor', 'attributedTo'].every(
        (by) =>
            !object.json.containsKey(by) || object.uris(by).contains(senderId),
      );
      return isSendersOwn ? object : null;
    }
    return null;
  }
}

typedef _Sender = ({RemoteActor? actor});

final class const _Unproven(final String why) implements Exception;

final class const _TooMuch(
  final Duration wait, {
  required final bool isWorthReporting,
}) implements Exception;
