import 'package:clock/clock.dart';
import 'package:halkyone_federation_server/federation.dart';
import 'package:halkyone_halkyon_server/src/federation/federation_config.dart';
import 'package:halkyone_halkyon_server/src/federation/followers.dart';
import 'package:halkyone_halkyon_server/src/federation/halkyon_actors.dart';
import 'package:halkyone_halkyon_server/src/federation/public_studysets.dart';
import 'package:halkyone_halkyon_server/src/federation/public_threads.dart';
import 'package:halkyone_halkyon_server/src/feed/feed_intake.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// How many one person may follow.
const maxFollowed = 500;

/// How many studysets inside one of another server are looked up.
const _maxBranches = 50;

/// How long its server is asked for them.
const _branchesTime = Duration(seconds: 30);

/// How often somebody has the instance look for whom to follow in an hour,
/// which asks other servers.
final _searchesPerPerson = DatabaseRateLimiter(
  RateLimiterConfig(
    domain: 'feed_follow',
    source: 'per_person',
    maxAttempts: 60,
    timeframe: const Duration(hours: 1),
  ),
);

Never _refused(FeedRefusal reason) =>
    throw FeedRefusedException(reason: reason);

/// Has [person] follow who or what [address] names. Throws a
/// [FeedRefusedException].
Future<FeedSource> followFor(
  Session session,
  UuidValue person,
  String address,
) async {
  if (!federatesOn(session.serverpod)) {
    _refused(FeedRefusal.notOffered);
  }
  if (!await federates(session, person)) {
    _refused(FeedRefusal.notVisible);
  }
  if (!await _searchesPerPerson.tryRecordAttempt(
    session,
    key: person.uuid,
  )) {
    _refused(FeedRefusal.tooOften);
  }
  final server = HalkyoneFederation.of(session.serverpod);
  final text = address.trim();
  final FeedFollow follow;
  try {
    final here = _nameHere(server, text);
    if (here != null) {
      follow = await _here(session, person, here);
    } else {
      final remote = text.contains('://')
          ? await _actorAt(session, text)
          : await server.findActor(session.federation(), text);
      if (remote == null) {
        _refused(FeedRefusal.notFound);
      }
      follow = followOf(remote, by: person);
    }
  } on FetchException catch (error) {
    _refused(
      error.failure == FetchFailure.unavailable
          ? FeedRefusal.notReached
          : FeedRefusal.notFound,
    );
  }
  // SELECT … FROM "feed_follow" WHERE "authUserId" = $1
  final followed = await FeedFollow.db.find(
    session,
    where: (t) => t.authUserId.equals(person),
  );
  final before = followed
      .where((each) => each.source == follow.source)
      .firstOrNull;
  if (before == null && followed.length >= maxFollowed) {
    _refused(FeedRefusal.tooMany);
  }
  if (follow.host != null) {
    // Asks again where it was never answered.
    try {
      await server.follow(
        session.federation(),
        await _identifierOf(session, person),
        Uri.parse(follow.source),
      );
    } on FetchException {
      _refused(FeedRefusal.notReached);
    }
  }
  if (before == null) {
    // INSERT INTO "feed_follow" … ON CONFLICT DO NOTHING
    await FeedFollow.db.insert(session, [follow], ignoreConflicts: true);
  }
  return await _sourceOf(session, person, before ?? follow);
}

/// Has [person] follow [source] no longer; its server is told.
Future<void> unfollowFor(
  Session session,
  UuidValue person,
  String source,
) => session.db.transaction((transaction) async {
  // DELETE FROM "feed_follow" WHERE "authUserId" = $1 AND "source" = $2
  final gone = await FeedFollow.db.deleteWhere(
    session,
    where: (t) => t.authUserId.equals(person) & t.source.equals(source),
    transaction: transaction,
  );
  if (gone.isEmpty || gone.single.host == null) {
    return;
  }
  if (federatesOn(session.serverpod)) {
    await HalkyoneFederation.of(session.serverpod).unfollow(
      session.federation(transaction),
      await _identifierOf(session, person, transaction: transaction),
      Uri.parse(source),
    );
  }
  // SELECT count(*) FROM "feed_follow" WHERE "source" = $1
  if (await FeedFollow.db.count(
        session,
        where: (t) => t.source.equals(source),
        transaction: transaction,
      ) ==
      0) {
    // What it posted is kept for nobody.
    await forgetSource(session, source, transaction: transaction);
  }
});

/// Whom and what [person] follows, by name.
Future<List<FeedSource>> sourcesOf(Session session, UuidValue person) async => [
  // SELECT … FROM "feed_follow" WHERE "authUserId" = $1 ORDER BY "name"
  for (final follow in await FeedFollow.db.find(
    session,
    where: (t) => t.authUserId.equals(person),
    orderBy: (t) => t.name,
  ))
    await _sourceOf(session, person, follow),
];

/// The studysets inside [source], which [person] follows.
Future<List<FeedBranch>> branchesOf(
  Session session,
  UuidValue person,
  String source,
) async {
  final follow = await _followOf(session, person, source);
  if (follow == null || follow.kind != 'studyset') {
    return const [];
  }
  // SELECT … FROM "feed_mute" WHERE "followId" = $1
  final muted = {
    for (final mute in await FeedMute.db.find(
      session,
      where: (t) => t.followId.equals(follow.id),
    ))
      mute.topic,
  };
  final branches = await _branches(session, follow);
  final shown = <String, bool>{};
  return [
    for (final branch in branches)
      FeedBranch(
        topic: branch.topic,
        title: branch.title,
        depth: branch.depth,
        // Not where what it is inside of isn't.
        shown: shown[branch.topic] =
            !muted.contains(branch.topic) && (shown[branch.within] ?? true),
      ),
  ];
}

/// Shows [person] the questions of [topic], inside of [source], or not.
Future<void> showBranchTo(
  Session session,
  UuidValue person,
  String source,
  String topic, {
  required bool shown,
}) async {
  final follow = await _followOf(session, person, source);
  if (follow == null) {
    throw NotFoundException(what: 'source');
  }
  // It and what is inside of it: other servers say only which studyset a
  // question is in, not what that is inside of.
  final topics = <String>{};
  for (final branch in await _branches(session, follow)) {
    if (branch.topic == topic || topics.contains(branch.within)) {
      topics.add(branch.topic);
    }
  }
  if (topics.isEmpty) {
    throw NotFoundException(what: 'topic');
  }
  await session.db.transaction((transaction) async {
    // DELETE FROM "feed_mute" WHERE "followId" = $1 AND "topic" = ANY($2)
    await FeedMute.db.deleteWhere(
      session,
      where: (t) => t.followId.equals(follow.id) & t.topic.inSet(topics),
      transaction: transaction,
    );
    if (!shown) {
      // INSERT INTO "feed_mute" …
      await FeedMute.db.insert(
        session,
        [
          for (final each in topics)
            FeedMute(followId: follow.id!, topic: each),
        ],
        transaction: transaction,
      );
    }
  });
}

/// Has [person] notified of what comes from [source], which they follow, from
/// now on, or not.
Future<void> notifyOf(
  Session session,
  UuidValue person,
  String source, {
  required bool on,
}) async {
  final follow = await _followOf(session, person, source);
  if (follow == null) {
    throw NotFoundException(what: 'source');
  }
  if (on != (follow.notifySince != null)) {
    // UPDATE "feed_follow" SET "notifySince" = $1 WHERE "id" = $2
    await FeedFollow.db.updateRow(
      session,
      follow.copyWith(notifySince: on ? clock.now().toUtc() : null),
      columns: (t) => [t.notifySince],
    );
  }
}

/// Forgets whom [person] follows, who is being deleted; whoever they are is
/// told with the rest.
Future<void> forgetFollowedBy(
  Session session,
  UuidValue person, {
  required Transaction transaction,
}) async {
  // DELETE FROM "feed_follow" WHERE "authUserId" = $1
  await FeedFollow.db.deleteWhere(
    session,
    where: (t) => t.authUserId.equals(person),
    transaction: transaction,
  );
}

Future<FeedFollow?> _followOf(
  Session session,
  UuidValue person,
  String source,
) =>
    // SELECT … FROM "feed_follow" WHERE "authUserId" = $1 AND "source" = $2
    FeedFollow.db.findFirstRow(
      session,
      where: (t) => t.authUserId.equals(person) & t.source.equals(source),
    );

Future<String> _identifierOf(
  Session session,
  UuidValue person, {
  Transaction? transaction,
}) async => (await federatedPerson(
  session,
  person,
  transaction: transaction,
))!.actorId.uuid;

/// The name of somebody or a studyset of here that [text] is; null for
/// what is elsewhere.
String? _nameHere(FederationServer<FederationContext> server, String text) {
  final own = {authorityOf(server.addresses.origin), server.accountDomain};
  if (text.contains('://')) {
    final uri = Uri.tryParse(text);
    if (uri == null || !own.contains(authorityOf(uri))) {
      return null;
    }
    if (server.addresses.identifierAt(uri) case final identifier?) {
      return identifier;
    }
    return switch (uri.pathSegments) {
      [final handle, ...] when handle.startsWith('@') => handle.substring(1),
      ['s', final name, ...] => name,
      _ => '',
    };
  }
  final name = text.startsWith('@') ? text.substring(1) : text;
  return switch (name.split('@')) {
    [final alone] => alone,
    [final name, final domain] when own.contains(domain.toLowerCase()) => name,
    _ => null,
  };
}

/// That [person] follows who or what is called [name] here.
Future<FeedFollow> _here(
  Session session,
  UuidValue person,
  String name,
) async {
  final server = HalkyoneFederation.of(session.serverpod);
  final context = session.federation();
  final actors = HalkyonActors(server.addresses);
  final actor =
      await actors.byIdentifier(context, name) ??
      switch (name.isEmpty ? null : await actors.identifierOf(context, name)) {
        final identifier? => await actors.byIdentifier(context, identifier),
        null => null,
      };
  final owner = actor == null ? null : await _ownerOf(session, actor);
  if (actor == null || owner == null) {
    _refused(FeedRefusal.notFound);
  }
  if (owner == person) {
    _refused(FeedRefusal.own);
  }
  // SELECT count(*) FROM "feedback_block"
  //   WHERE "authorId" = $1 AND "blockedId" = $2
  if (await FeedbackBlock.db.count(
        session,
        where: (t) => t.authorId.equals(owner) & t.blockedId.equals(person),
      ) >
      0) {
    _refused(FeedRefusal.notFound);
  }
  return FeedFollow(
    authUserId: person,
    source: '${server.addresses.actor(actor.identifier)}',
    kind: actor.type == ActorType.group ? 'studyset' : 'person',
    name: '@${actor.username}@${server.accountDomain}',
    displayName: actor.name,
    url: '${actor.url}',
    createdAt: clock.now().toUtc(),
  );
}

/// Whose [actor], of here, is.
Future<UuidValue?> _ownerOf(Session session, LocalActor actor) async {
  final id = UuidValue.fromString(actor.identifier);
  // SELECT … FROM "federated_person" WHERE "actorId" = $1
  final person = await FederatedPerson.db.findFirstRow(
    session,
    where: (t) => t.actorId.equals(id),
  );
  // SELECT … FROM "published_part" WHERE "actorId" = $1
  return person?.authUserId ??
      (await PublishedPart.db.findFirstRow(
        session,
        where: (t) => t.actorId.equals(id),
      ))?.authUserId;
}

/// Who is at [address] on another server; null for nobody.
Future<RemoteActor?> _actorAt(Session session, String address) async {
  final uri = uriOf(address);
  if (uri == null) {
    return null;
  }
  final server = HalkyoneFederation.of(session.serverpod);
  final object = await server.fetch(session.federation(), uri);
  return object.types.any(actorTypes.contains)
      ? await server.remoteActor(session.federation(), object.id!)
      : null;
}

Future<FeedSource> _sourceOf(
  Session session,
  UuidValue person,
  FeedFollow follow,
) async {
  final server = HalkyoneFederation.of(session.serverpod);
  final context = session.federation();
  final isHere = follow.host == null;
  // As it is called now, where it may be seen.
  final actor = isHere
      ? await HalkyonActors(server.addresses).byIdentifier(
          context,
          server.addresses.identifierAt(Uri.parse(follow.source))!,
        )
      : null;
  return FeedSource(
    source: follow.source,
    kind: follow.kind,
    name: actor == null
        ? follow.name
        : '@${actor.username}@${server.accountDomain}',
    displayName: actor?.name ?? follow.displayName,
    url: follow.url,
    here: isHere,
    notifies: follow.notifySince != null,
    accepted:
        isHere ||
        ((await server.following(
              context,
              await _identifierOf(session, person),
              Uri.parse(follow.source),
            ))?.isAccepted ??
            false),
  );
}

/// A studyset inside one followed, right inside of what is at `within`.
typedef _Branch = ({String topic, String title, int depth, String within});

/// The studysets inside of who [follow] follows, each before what is inside
/// of it.
Future<List<_Branch>> _branches(Session session, FeedFollow follow) async {
  final server = HalkyoneFederation.of(session.serverpod);
  final branches = <_Branch>[];
  if (follow.host == null) {
    final root = await publicStudysetOf(
      session,
      UuidValue.fromString(
        server.addresses.identifierAt(Uri.parse(follow.source))!,
      ),
    );
    void visit(PublishedPart part, String within, int depth) {
      final inside = [
        for (final each in root!.tree.values)
          if (each.parentStudysetId == part.studysetId) each,
      ]..sort((a, b) => a.position.compareTo(b.position));
      for (final each in inside) {
        final topic = '${server.addresses.actor(each.actorId.uuid)}';
        branches.add(
          (topic: topic, title: each.title, depth: depth, within: within),
        );
        visit(each, topic, depth + 1);
      }
    }

    if (root != null) {
      visit(root.part, follow.source, 1);
    }
    return branches;
  }
  final source = Uri.parse(follow.source);
  final seen = {source};
  final asking = Stopwatch()..start();
  Future<void> visit(Uri uri, int depth) async {
    final RemoteActor actor;
    try {
      actor = await server.remoteActor(session.federation(), uri);
    } on FetchException {
      return;
    }
    for (final each in actor.uris('studysets')) {
      // Those it doesn't give are asked for too.
      if (seen.length > _maxBranches || asking.elapsed > _branchesTime) {
        return;
      }
      if (!isSameOrigin(each, source) || !seen.add(each)) {
        continue;
      }
      final RemoteActor inside;
      try {
        inside = await server.remoteActor(session.federation(), each);
      } on FetchException {
        continue;
      }
      // Its name is its whole path (`HalkyonActors`).
      final path = oneLine(inside.text('name') ?? '', length: 1000);
      branches.add(
        (
          topic: '$each',
          title: path?.split(' › ').last ?? nameOf(inside),
          depth: depth,
          within: '$uri',
        ),
      );
      await visit(each, depth + 1);
    }
  }

  await visit(source, 1);
  return branches;
}
