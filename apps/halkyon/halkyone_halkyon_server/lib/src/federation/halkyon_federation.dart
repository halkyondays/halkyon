import 'dart:io';

import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_federation_server/federation.dart';
import 'package:halkyone_halkyon_server/src/federation/federation_config.dart';
import 'package:halkyone_halkyon_server/src/federation/foreign_posts.dart';
import 'package:halkyone_halkyon_server/src/federation/halkyon_actors.dart';
import 'package:halkyone_halkyon_server/src/federation/page_limit.dart';
import 'package:halkyone_halkyon_server/src/federation/reports.dart';
import 'package:halkyone_halkyon_server/src/federation/told_posts.dart';
import 'package:halkyone_halkyon_server/src/feed/feed_intake.dart';
import 'package:halkyone_halkyon_server/src/feed/feed_reader.dart';
import 'package:halkyone_halkyon_server/src/feed/following.dart';
import 'package:halkyone_halkyon_server/src/feed/replies.dart';
import 'package:halkyone_halkyon_server/src/feedback/feedback_elsewhere.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';

/// Sets federation over ActivityPub up on [pod], with its routes, before it
/// starts (ADR 0050); nothing where the operator hasn't switched it on
/// ([federatesOn]). Throws a [StateError] where they have but gave no
/// `federationKey`. Tests give the [origin] others reach the instance at,
/// and the [transport] it reaches them by.
void setUpFederation(
  Serverpod pod, {
  Uri? origin,
  FederationTransport? transport,
}) {
  if (!federatesOn(pod)) {
    return;
  }
  final reachedAt = origin ?? webOrigin(pod);
  HalkyoneFederation.configure(
    pod,
    origin: reachedAt,
    accountDomain: accountDomain(pod),
    actors: HalkyonActors(FederationAddresses(reachedAt)),
    software: Software(
      name: 'halkyon',
      // The server doesn't know its release.
      version: 'unknown',
      repository: Uri.tryParse(sourceCodeUrl(pod)),
    ),
    isOpenToSignUps: signUpModeOf(pod) == SignUpMode.open,
    listeners: {
      'Flag': takeReport,
      'Create': _both(takePost, takeIntoFeed),
      'Update': _both(takeEdit, takeEditIntoFeed),
      'Delete': _both(
        _both(takeDeletion, takeDeletionFromFeed),
        takeDeletionFromFeedback,
      ),
      'Offer': takeFeedback,
      'Announce': takeBoostIntoFeed,
      'Undo': takeBackFromFeed,
      'Move': takeMoveIntoFeed,
    },
    visitorLimit: pageLimit,
    transport: transport,
  );
  addFederationRoutes(pod);
}

/// What comes in goes to the discussions ([first]), then to who follows its
/// sender ([then]).
ActivityListener<FederationContext> _both(
  ActivityListener<FederationContext> first,
  ActivityListener<FederationContext> then,
) => (context, activity) async {
  await first(context, activity);
  await then(context, activity);
};

/// Has [pod], which has started, deliver what its people and studysets post,
/// and read what those followed elsewhere pass on; nothing where it doesn't
/// federate.
void startFederation(Serverpod pod) {
  if (!federatesOn(pod)) {
    return;
  }
  FederationWorker.start(pod);
  FeedReader.start(pod);
}

/// Forgets, for other servers, [person] and the studysets they published,
/// within the [transaction] deleting them and before their rows go. The
/// servers that know them are told, and asked to delete what they have, and
/// so are those what they wrote in discussions reached ([reach]).
/// Where the instance doesn't federate now but did, that waits until it does
/// ([forgetTheGone]).
Future<void> forgetFederated(
  Session session,
  UuidValue person, {
  required Reach reach,
  required Transaction transaction,
}) async {
  if (federatesOn(session.serverpod)) {
    // SELECT … FROM "federated_person" WHERE "authUserId" = $1
    final people = await FederatedPerson.db.find(
      session,
      where: (t) => t.authUserId.equals(person),
      transaction: transaction,
    );
    // SELECT … FROM "published_part" WHERE "authUserId" = $1
    final parts = await PublishedPart.db.find(
      session,
      where: (t) => t.authUserId.equals(person),
      transaction: transaction,
    );
    final server = HalkyoneFederation.of(session.serverpod);
    final context = session.federation(transaction);
    final answered = await answeredBy(
      session,
      person,
      transaction: transaction,
    );
    final partners = await feedbackPartnersOf(
      session,
      person,
      transaction: transaction,
    );
    // Before their studysets, whose followers may have what they wrote.
    for (final person in people) {
      await server.deleteActor(
        context,
        person.actorId.uuid,
        actors: {...reach.actors, ...answered, ...partners},
        followersOf: reach.followersOf,
      );
    }
    for (final part in parts) {
      await server.deleteActor(context, part.actorId.uuid);
    }
  }
  await forgetFollowedBy(session, person, transaction: transaction);
  await forgetReplies(session, person, transaction: transaction);
  await forgetFeedbackElsewhere(session, person, transaction: transaction);
  // Whom they blocked on other servers, and what those reported of them.
  // DELETE FROM "federation_block" WHERE "authUserId" = $1
  await FederationBlock.db.deleteWhere(
    session,
    where: (t) => t.authUserId.equals(person),
    transaction: transaction,
  );
  // DELETE FROM "federation_report" WHERE "authUserId" = $1
  await FederationReport.db.deleteWhere(
    session,
    where: (t) => t.authUserId.equals(person),
    transaction: transaction,
  );
  // DELETE FROM "federated_person" WHERE "authUserId" = $1
  await FederatedPerson.db.deleteWhere(
    session,
    where: (t) => t.authUserId.equals(person),
    transaction: transaction,
  );
}

/// Tells other servers of those here they know who went while the instance
/// didn't federate; a failure is reported here, and the next start tries
/// again.
Future<void> forgetTheGone(Serverpod pod) async {
  if (!federatesOn(pod)) {
    return;
  }
  try {
    await pod.withSession((session) async {
      final server = HalkyoneFederation.of(pod);
      final context = session.federation();
      // SELECT "actorId" FROM …
      final here = {
        for (final row in await session.db.unsafeQuery(
          'SELECT "actorId"::text FROM "federated_person" '
          'UNION SELECT "actorId"::text FROM "published_part"',
        ))
          row.first! as String,
      };
      for (final actor in await server.actorsWithKeys(context)) {
        if (actor != instanceIdentifier && !here.contains(actor)) {
          await server.deleteActor(context, actor);
        }
      }
    });
  } on Object catch (error) {
    stderr.writeln('Telling other servers who is gone failed: $error');
  }
}
