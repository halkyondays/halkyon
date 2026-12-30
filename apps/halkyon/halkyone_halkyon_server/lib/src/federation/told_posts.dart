import 'package:clock/clock.dart';
import 'package:halkyone_federation_server/federation.dart';
import 'package:halkyone_halkyon_server/src/federation/federation_config.dart';
import 'package:halkyone_halkyon_server/src/federation/public_studysets.dart';
import 'package:halkyone_halkyon_server/src/federation/public_threads.dart';
import 'package:halkyone_halkyon_server/src/feed/feed_intake.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart' hide Note;
import 'package:serverpod/serverpod.dart';

// Telling other servers what is written in discussions here (ADR 0050): the
// writer's followers, whoever it answers, and the followers of the studyset
// asked about and of every one it is inside of. All of it in the transaction
// that writes the post, so if and only if that holds; nothing where not
// everyone may see it.

/// Makes the keys [writer] signs with, which takes a second or more, before
/// the transaction that writes a post of theirs.
Future<void> prepareToTell(Session session, UuidValue writer) async {
  if (await federates(session, writer)) {
    final person = await federatedPerson(session, writer);
    await HalkyoneFederation.of(
      session.serverpod,
    ).prepareActor(session.federation(), person!.actorId.uuid);
  }
}

/// Tells of [post], which somebody here just wrote.
Future<void> tellOfPost(
  Session session,
  DiscussionPost post, {
  required Transaction transaction,
}) async {
  if (!await federates(session, post.authUserId!, transaction: transaction)) {
    return;
  }
  final server = HalkyoneFederation.of(session.serverpod);
  // Known to others from here on: what is under it is only where it is.
  // INSERT INTO "fediverse_post" …
  await FediversePost.db.insertRow(
    session,
    FediversePost(
      postId: post.id!,
      uri: '${server.addresses.object(discussionObjectId(post.id!))}',
      at: clock.now().toUtc(),
      boosts: const {},
    ),
    transaction: transaction,
  );
  final told = await _say(
    session,
    post,
    transaction,
    (note, sender) => server.posts.post(
      session.federation(transaction),
      sender: sender,
      note: note,
      audience: const Audience.public(),
    ),
  );
  if (!told) {
    // It is in a question others can't see: it stays here, for good.
    // DELETE FROM "fediverse_post" WHERE "postId" = $1
    await FediversePost.db.deleteWhere(
      session,
      where: (t) => t.postId.equals(post.id),
      transaction: transaction,
    );
  }
}

/// Tells that [post], by somebody here, says something else now.
Future<void> tellOfEdit(
  Session session,
  DiscussionPost post, {
  required Transaction transaction,
}) async {
  if (!federatesOn(session.serverpod)) {
    return;
  }
  final server = HalkyoneFederation.of(session.serverpod);
  final (:actors, :followersOf) = await _reachOf(session, post, transaction);
  await _say(
    session,
    post,
    transaction,
    (note, sender) => server.posts.edit(
      session.federation(transaction),
      sender: sender,
      note: note,
      audience: Audience.public(
        actors: actors,
        followersOf: followersOf,
      ),
    ),
  );
}

/// Has [say] tell of [post], and the studysets pass that on; whether everyone
/// may see it, so whether it did.
Future<bool> _say(
  Session session,
  DiscussionPost post,
  Transaction transaction,
  Future<Uri> Function(Note note, String sender) say,
) async {
  final server = HalkyoneFederation.of(session.serverpod);
  final question = post.kind == 'question'
      ? post
      // SELECT … FROM "discussion_post" WHERE "id" = $1
      : await DiscussionPost.db.findById(
          session,
          post.questionId!,
          transaction: transaction,
        );
  final thread = question == null
      ? null
      : await PublicThread.of(session, question, transaction: transaction);
  final public = await thread?.find(post);
  final it = public == null
      ? null
      : await thread!.noteOf(public, server.addresses);
  if (it == null) {
    return false;
  }
  final activity = await say(it.note, it.sender);
  await passOn(
    session,
    (await server.activityAt(session.federation(transaction), activity))!,
    within: thread!.studysets,
    transaction: transaction,
  );
  if (post.kind == 'question') {
    await showQuestion(session, thread, transaction: transaction);
  }
  return true;
}

/// Tells that [post], by somebody here, is about to be deleted with what
/// goes with it, wherever it was told of, visible now or not.
Future<void> tellOfDeletion(
  Session session,
  DiscussionPost post, {
  required Transaction transaction,
}) async {
  final writer = post.authUserId;
  if (!federatesOn(session.serverpod) || writer == null) {
    return;
  }
  final sender = await federatedPerson(
    session,
    writer,
    transaction: transaction,
  );
  if (sender == null) {
    return;
  }
  // SELECT … FROM "discussion_post" WHERE "questionId" = $1 OR "parentId" = $1
  final under = await DiscussionPost.db.find(
    session,
    where: (t) => t.questionId.equals(post.id) | t.parentId.equals(post.id),
    transaction: transaction,
  );
  // Others' replies keep it, and all under it, as it is emptied.
  final going = [
    if (under.every((reply) => reply.authUserId == writer)) ...under,
    post,
  ];
  final server = HalkyoneFederation.of(session.serverpod);
  final context = session.federation(transaction);
  final (:actors, :followersOf) = await _reachOf(session, post, transaction);
  final question = post.kind == 'question'
      ? post
      : await DiscussionPost.db.findById(
          session,
          post.questionId!,
          transaction: transaction,
        );
  final studyset = question == null
      ? null
      : await studysetAskedAbout(session, question, transaction: transaction);
  for (final each in going) {
    // SELECT count(*) FROM "fediverse_post" WHERE "postId" = $1
    if (await FediversePost.db.count(
          session,
          where: (t) => t.postId.equals(each.id),
          transaction: transaction,
        ) ==
        0) {
      continue;
    }
    final activity = await server.posts.delete(
      context,
      sender: sender.actorId.uuid,
      id: discussionObjectId(each.id!),
      audience: Audience.public(
        actors: actors,
        followersOf: followersOf,
      ),
    );
    if (studyset != null) {
      await passOn(
        session,
        (await server.activityAt(context, activity))!,
        within: [studyset.part, ...studyset.above],
        transaction: transaction,
      );
    }
  }
}

/// Takes the question [post] out of the studysets' posts now that its
/// author hid it, or shows it there again. Its writer's own followers keep
/// what they have.
Future<void> tellOfHiding(
  Session session,
  DiscussionPost post, {
  required Transaction transaction,
}) async {
  if (post.kind != 'question' || !federatesOn(session.serverpod)) {
    return;
  }
  if (post.hiddenAt == null) {
    final thread = await PublicThread.of(
      session,
      post,
      transaction: transaction,
    );
    if (thread != null) {
      await showQuestion(session, thread, transaction: transaction);
    }
    return;
  }
  // SELECT … FROM "fediverse_post" WHERE "postId" = $1
  final known = await FediversePost.db.findFirstRow(
    session,
    where: (t) => t.postId.equals(post.id),
    transaction: transaction,
  );
  if (known == null || known.boosts.isEmpty) {
    return;
  }
  final server = HalkyoneFederation.of(session.serverpod);
  final writer = post.authUserId == null
      ? null
      : await federatedPerson(
          session,
          post.authUserId!,
          transaction: transaction,
        );
  final author = writer == null
      ? Uri.parse(known.remote ?? known.uri)
      : server.addresses.actor(writer.actorId.uuid);
  for (final MapEntry(key: studyset, value: activity) in known.boosts.entries) {
    await server.posts.unboost(
      session.federation(transaction),
      sender: studyset,
      activity: Uri.parse(activity),
      object: Uri.parse(known.uri),
      author: author,
    );
  }
  // UPDATE "fediverse_post" SET "boosts" = '{}' WHERE "id" = $1
  await FediversePost.db.updateRow(
    session,
    known.copyWith(boosts: const {}),
    columns: (t) => [t.boosts],
    transaction: transaction,
  );
}

/// Has the studysets of [thread] show its question to their followers here,
/// and those that somebody elsewhere follows, and don't yet, to theirs.
Future<void> showQuestion(
  Session session,
  PublicThread thread, {
  required Transaction transaction,
}) async {
  await addQuestionToFeed(session, thread, transaction: transaction);
  final server = HalkyoneFederation.of(session.serverpod);
  final known = thread.question.known;
  final boosts = {...known.boosts};
  for (final studyset in await _followed(
    session,
    thread.studysets,
    transaction,
  )) {
    if (!boosts.containsKey(studyset)) {
      boosts[studyset] =
          '${await server.posts.boost(
            session.federation(transaction),
            sender: studyset,
            object: Uri.parse(known.uri),
            author: await thread.writerOf(
              thread.question,
              server.addresses,
            ),
          )}';
    }
  }
  // UPDATE "fediverse_post" SET "boosts" = $1 WHERE "id" = $2
  await FediversePost.db.updateRow(
    session,
    known.copyWith(boosts: boosts),
    columns: (t) => [t.boosts],
    transaction: transaction,
  );
}

/// Has those of the studysets [within] that somebody follows pass [activity] on
/// to their followers, as it was sent.
Future<void> passOn(
  Session session,
  Map<String, Object?> activity, {
  required List<PublishedPart> within,
  required Transaction transaction,
}) async {
  final server = HalkyoneFederation.of(session.serverpod);
  for (final studyset in await _followed(session, within, transaction)) {
    await server.posts.passOn(
      session.federation(transaction),
      sender: studyset,
      activity: activity,
    );
  }
}

Future<List<String>> _followed(
  Session session,
  List<PublishedPart> studysets,
  Transaction transaction,
) async => [
  for (final part in studysets)
    if ((await HalkyoneFederation.of(session.serverpod).followers(
      session.federation(transaction),
      part.actorId.uuid,
      limit: 1,
    )).isNotEmpty)
      part.actorId.uuid,
];

/// How many of those who wrote in a question are told of a change at most.
const _maxWriters = 100;

/// Who may have a post without following who wrote it: whoever wrote in the
/// same question on other servers, and the followers of the studysets that
/// showed it.
typedef Reach = ({Set<Uri> actors, Set<String> followersOf});

/// The [Reach] of [post].
Future<Reach> _reachOf(
  Session session,
  DiscussionPost post,
  Transaction transaction,
) async {
  final question = post.questionId ?? post.id!;
  // SELECT "id" FROM "discussion_post" WHERE "questionId" = $1
  final posts = <UuidValue>{
    question,
    for (final each in await DiscussionPost.db.find(
      session,
      where: (t) => t.questionId.equals(question),
      transaction: transaction,
    ))
      each.id!,
  };
  // SELECT … FROM "fediverse_post" WHERE "postId" = ANY($1)
  final known = await FediversePost.db.find(
    session,
    where: (t) => t.postId.inSet(posts),
    transaction: transaction,
  );
  return (
    actors: {
      for (final each in known)
        if (each.remote case final remote?) Uri.parse(remote),
    }.take(_maxWriters).toSet(),
    followersOf: {for (final each in known) ...each.boosts.keys},
  );
}

/// The [Reach] of everything [person] wrote in discussions, before it is
/// deleted with them.
Future<Reach> reachOfPerson(
  Session session,
  UuidValue person, {
  required Transaction transaction,
}) async {
  final actors = <Uri>{};
  final followersOf = <String>{};
  if (federatesOn(session.serverpod)) {
    final questions = <UuidValue>{};
    // SELECT … FROM "discussion_post" WHERE "authUserId" = $1
    for (final post in await DiscussionPost.db.find(
      session,
      where: (t) => t.authUserId.equals(person),
      transaction: transaction,
    )) {
      if (questions.add(post.questionId ?? post.id!)) {
        final reach = await _reachOf(session, post, transaction);
        actors.addAll(reach.actors);
        followersOf.addAll(reach.followersOf);
      }
    }
  }
  return (actors: actors, followersOf: followersOf);
}
