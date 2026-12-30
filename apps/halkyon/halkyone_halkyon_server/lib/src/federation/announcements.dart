import 'package:halkyone_federation_server/federation.dart';
import 'package:halkyone_halkyon_server/src/federation/public_studysets.dart';
import 'package:halkyone_halkyon_server/src/federation/release_notes.dart';
import 'package:halkyone_halkyon_server/src/feed/feed_intake.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';

/// Tells the followers here and on other servers of release [version] of
/// [published], in [transaction], so if and only if it holds: the author's
/// where it is its first, else the studyset's. The studysets in it that it
/// [changed] pass the same post on to followers of their own, so whoever
/// follows several of them is shown it once. Nothing where the instance
/// doesn't federate or the author hasn't switched it on.
Future<void> announceRelease(
  Session session, {
  required PublishedStudyset published,
  required int version,
  required List<PublishedPart> changed,
  required Transaction transaction,
}) async {
  if (!await federates(
    session,
    published.authUserId,
    transaction: transaction,
  )) {
    return;
  }
  final server = HalkyoneFederation.of(session.serverpod);
  final context = session.federation(transaction);
  final post = await releaseNoteAt(
    session,
    server.addresses,
    published.publicId.uuid,
    version,
    transaction: transaction,
  );
  if (post == null) {
    return;
  }
  await addReleaseToFeed(
    session,
    published: published,
    version: version,
    uri: server.addresses.object(post.note.id),
    sources: {
      server.addresses.actor(post.sender),
      for (final part in changed) server.addresses.actor(part.actorId.uuid),
    },
    transaction: transaction,
  );
  final followed = [
    for (final part in changed)
      if ((await server.followers(
        context,
        part.actorId.uuid,
        limit: 1,
      )).isNotEmpty)
        part.actorId.uuid,
  ];
  for (final studyset in followed) {
    // Its title or description may be another now.
    await server.updateActor(context, studyset);
  }
  final document = post.document(server);
  final terms = document.remove('@context')! as List<Object?>;
  await server.publish(
    context,
    sender: post.sender,
    type: 'Create',
    object: document,
    audience: const Audience.public(),
    terms: [
      for (final term in terms)
        if (term is! String) term,
    ],
  );
  for (final studyset in followed) {
    if (studyset != post.sender) {
      await server.posts.boost(
        context,
        sender: studyset,
        object: server.addresses.object(post.note.id),
        author: server.addresses.actor(post.sender),
      );
    }
  }
}

/// Makes the keys the next release of [published] is signed with, which
/// takes a second or more, before its transaction.
Future<void> prepareAnnouncement(
  Session session,
  PublishedStudyset published,
) async {
  if (!await federates(session, published.authUserId)) {
    return;
  }
  // SELECT … FROM "published_part"
  //   WHERE "authUserId" = $1 AND "studysetId" = $2
  final root = await PublishedPart.db.findFirstRow(
    session,
    where: (t) =>
        t.authUserId.equals(published.authUserId) &
        t.studysetId.equals(published.studysetId),
  );
  if (root != null) {
    await HalkyoneFederation.of(
      session.serverpod,
    ).prepareActor(session.federation(), root.actorId.uuid);
  }
}
