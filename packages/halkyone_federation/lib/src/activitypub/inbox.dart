import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:halkyone_federation/src/activitypub/documents.dart';
import 'package:halkyone_federation/src/activitypub/federation_client.dart';
import 'package:halkyone_federation/src/activitypub/follows.dart';
import 'package:halkyone_federation/src/activitypub/remote_actors.dart';
import 'package:halkyone_federation/src/activitypub/senders.dart';
import 'package:halkyone_federation/src/activitypub/store.dart';
import 'package:halkyone_federation/src/crypto/canonical_json.dart';
import 'package:halkyone_federation/src/net/http_message.dart';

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

/// What another server reports to whoever moderates this one (`Flag`): in
/// its own words or its people's, which nothing proves.
typedef Report = ({
  /// The local actors reported, by their identifiers.
  Set<String> actors,

  /// The IDs of the local objects reported, as `FederationAddresses.object`
  /// was given them.
  Set<String> objects,

  /// Why, as plain text: whoever shows it as HTML escapes it. Empty for
  /// nothing said.
  String text,
});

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
  required final Senders<C> _senders,
}) {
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
    final ReceivedActivity received;
    final Move? move;
    final bool isPassedOn;
    try {
      final sender = await _senders.ofActivity(
        context,
        request,
        activity,
        senderId,
      );
      isPassedOn = sender.isPassedOn;
      received = ReceivedActivity(
        activity: activity,
        senderId: senderId,
        sender: sender.actor,
        recipient: recipient,
        object: _trustedObject(activity, senderId),
      );
      move = await _follows.moveOf(context, received);
    } on Unproven catch (error) {
      _log(
        context,
        'Refused ${_short(activity.type)} from ${_short('$senderId')}: '
        '${error.why}',
      );
      return HttpAnswer(401);
    } on TooMuch catch (error) {
      if (error.isWorthReporting) {
        _log(context, 'Too much from ${authorityOf(senderId)}: told to wait.');
      }
      return error.answer;
    } on FetchException catch (error) {
      // Told again later, it may be possible to tell.
      _log(context, 'Not known yet where ${_short('$senderId')} moved: $error');
      return HttpAnswer(503);
    }

    await _store.atomically(context, (context) async {
      final isNew = await _store.addReceived(
        context,
        id,
        inbox: recipient ?? '',
        now: clock.now(),
        isPassedOn: isPassedOn,
      );
      if (isNew) {
        await _follows.apply(context, received, move: move);
        await _listeners[activity.type]?.call(context, received);
      }
    });
    return HttpAnswer(202);
  }

  /// What others call themselves, for the log.
  static String _short(String text) => text.length <= 200
      ? jsonEncode(text)
      : '${jsonEncode(text.substring(0, 200))}…';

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
