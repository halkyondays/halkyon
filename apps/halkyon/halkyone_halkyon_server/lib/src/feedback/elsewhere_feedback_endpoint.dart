import 'dart:typed_data';

import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_halkyon_server/src/feedback/feedback_elsewhere.dart';
import 'package:halkyone_halkyon_server/src/feedback/feedback_endpoint.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// Reports and suggestions between instances: the caller's on studysets of
/// others, and what people there wrote on the caller's (ADR 0005, rule 6).
/// Apart from [FeedbackEndpoint] and [InboxEndpoint], as both sides are told
/// at once, not with a sync: an app that doesn't know so is shown none.
/// Reading one is marked by [InboxEndpoint.markSeen], as any; those on one
/// studyset are in [FeedbackEndpoint.threadsElsewhere].
class ElsewhereFeedbackEndpoint extends Endpoint {
  @override
  Set<Scope> get requiredScopes => {identified};

  /// Whether the caller can write to the author of the studyset of another
  /// instance known here as [publicId]: throws a [FeedRefusedException] where
  /// not, before they have written anything.
  Future<void> check(Session session, UuidValue publicId) async {
    await reachableAuthor(session, _caller(session), publicId);
  }

  /// Sends a thread of [kind] ('report' or 'suggestion') saying [payload], as
  /// a `FeedbackThread` has it, to the author of the studyset known here as
  /// [publicId]; returns its id. Throws a [FeedRefusedException].
  Future<UuidValue> write(
    Session session,
    UuidValue publicId,
    String kind,
    String payload,
  ) => writeElsewhere(
    session,
    _caller(session),
    publicId,
    kind: kind,
    payload: payload,
  );

  /// Replies [payload], as a `FeedbackMessage` has it, in the caller's thread
  /// [threadId]. Throws a [NotFoundException] for one that isn't, or a
  /// [FeedRefusedException].
  Future<void> reply(Session session, UuidValue threadId, String payload) =>
      replyElsewhere(session, _caller(session), threadId, payload);

  /// Decides [decision], as a `FeedbackDecision` has it, on the thread
  /// [threadId] on a studyset of the caller's; throws as [reply] does.
  Future<void> decide(Session session, UuidValue threadId, String decision) =>
      decideElsewhere(session, _caller(session), threadId, decision);

  /// The threads the caller wrote and those on their studysets, the most
  /// recently active first.
  Future<List<FeedbackView>> inbox(Session session) =>
      feedbackElsewhere(session, viewer: _caller(session), mine: true);

  /// How many of them have something new.
  Future<int> unseen(Session session) async =>
      (await inbox(session)).where((thread) => thread.unseen).length;

  /// The file [sha256] that the suggestion [threadId] on a studyset of the
  /// caller's names, from its writer's instance. Throws a
  /// [NotFoundException].
  Future<ByteData> file(Session session, UuidValue threadId, String sha256) =>
      suggestedFile(session, _caller(session), threadId, sha256);

  static UuidValue _caller(Session session) =>
      session.authenticated!.authUserId;
}
