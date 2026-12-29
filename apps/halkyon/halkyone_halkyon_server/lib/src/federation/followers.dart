import 'package:clock/clock.dart';
import 'package:halkyone_federation_server/federation.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';

// Who on other servers follows a person here and their studysets: listed for
// that person alone, removed and blocked (ADR 0050).

/// How many followers are listed at once.
const followersPageSize = 50;

/// What others know [remote] by: `@bob@mastodon.example`.
String nameOf(RemoteActor remote) {
  final username = remote.username?.trim();
  return username == null || username.isEmpty
      ? '${remote.id}'
      : '@$username@${authorityOf(remote.id)}';
}

/// What other servers know [person] and every studyset they published by, gone
/// and withdrawn ones too: whoever follows one still does.
Future<({String? person, Map<String, String> studysets})> _actorsOf(
  Session session,
  UuidValue person, {
  Transaction? transaction,
}) async {
  // SELECT … FROM "federated_person" WHERE "authUserId" = $1
  final federated = await FederatedPerson.db.findFirstRow(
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
  return (
    person: federated?.actorId.uuid,
    studysets: {for (final part in parts) part.actorId.uuid: part.title},
  );
}

/// Who follows [person] or studysets of theirs, [followersPageSize] after
/// the address [after].
Future<List<FediverseFollower>> followersOf(
  Session session,
  UuidValue person, {
  Uri? after,
}) async {
  final actors = await _actorsOf(session, person);
  final followers = await HalkyoneFederation.of(session.serverpod)
      .followersOfSome(
        session.federation(),
        {?actors.person, ...actors.studysets.keys},
        limit: followersPageSize,
        after: after,
      );
  return [
    for (final (actor: remote, :follows) in followers)
      FediverseFollower(
        remote: '${remote.id}',
        name: nameOf(remote),
        displayName: switch (remote.text('name')?.trim()) {
          null || '' => null,
          final name => String.fromCharCodes(name.runes.take(100)),
        },
        followsPerson: follows.contains(actors.person),
        studysets: [
          for (final MapEntry(key: actor, value: title)
              in actors.studysets.entries)
            if (follows.contains(actor)) title,
        ]..sort(),
      ),
  ];
}

/// Has [remote] follow neither [person] nor a studyset of theirs any more;
/// their server is told. They may ask again.
Future<void> removeFollowerOf(
  Session session,
  UuidValue person,
  Uri remote, {
  Transaction? transaction,
}) async {
  final server = HalkyoneFederation.of(session.serverpod);
  final actors = await _actorsOf(session, person, transaction: transaction);
  for (final actor in [?actors.person, ...actors.studysets.keys]) {
    await server.removeFollower(
      session.federation(transaction),
      actor,
      remote,
    );
  }
}

/// Has [remote] follow neither [person] nor a studyset of theirs, now or
/// later: whenever they ask, they are told no, and nothing else. Throws a
/// [NotFoundException] for somebody this server doesn't know.
Future<void> blockFollowerOf(Session session, UuidValue person, Uri remote) =>
    session.db.transaction((transaction) async {
      final known = await HalkyoneFederation.of(
        session.serverpod,
      ).knownActor(session.federation(transaction), remote);
      if (known == null) {
        throw NotFoundException(what: 'follower');
      }
      // INSERT INTO "federation_block" … ON CONFLICT DO NOTHING
      await FederationBlock.db.insert(
        session,
        [
          FederationBlock(
            authUserId: person,
            remote: '${known.id}',
            name: nameOf(known),
            createdAt: clock.now().toUtc(),
          ),
        ],
        ignoreConflicts: true,
        transaction: transaction,
      );
      await removeFollowerOf(
        session,
        person,
        known.id,
        transaction: transaction,
      );
    });

/// Whether whoever [actor] is, or whose studyset it is, blocked [remote].
Future<bool> blocksFollower(
  Session session, {
  required UuidValue actor,
  required Uri remote,
  Transaction? transaction,
}) async {
  final rows = await session.db.unsafeQuery(
    'SELECT 1 FROM "federation_block" b WHERE b."remote" = @remote '
    'AND b."authUserId" IN ('
    'SELECT "authUserId" FROM "federated_person" WHERE "actorId" = @actor '
    'UNION '
    'SELECT "authUserId" FROM "published_part" WHERE "actorId" = @actor)',
    parameters: QueryParameters.named({
      'remote': '$remote',
      'actor': actor.uuid,
    }),
    transaction: transaction,
  );
  return rows.isNotEmpty;
}
