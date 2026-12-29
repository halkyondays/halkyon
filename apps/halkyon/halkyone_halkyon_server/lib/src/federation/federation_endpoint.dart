import 'package:clock/clock.dart';
import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_federation_server/federation.dart';
import 'package:halkyone_halkyon_server/src/federation/federation_config.dart';
import 'package:halkyone_halkyon_server/src/federation/followers.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// Whether the caller and the studysets they published can be followed from
/// other servers and have pages everyone can read (ADR 0050). Off until
/// they switch it on, and only where the instance federates.
class FederationEndpoint extends Endpoint {
  @override
  Set<Scope> get requiredScopes => {identified};

  /// Whether the instance offers it, and whether the caller switched it on.
  Future<FederationChoice> choice(Session session) async {
    final person = session.authenticated!.authUserId;
    // SELECT … FROM "federated_person" WHERE "authUserId" = $1
    final federated = await FederatedPerson.db.findFirstRow(
      session,
      where: (t) => t.authUserId.equals(person),
    );
    final profile = await profileOf(session, person);
    return FederationChoice(
      offered: federatesOn(session.serverpod),
      isOn: federated != null && federated.pausedAt == null,
      address: profile == null ? null : '@${profile.address}',
    );
  }

  /// Switches it on ([isOn]) or off. On fixes the caller's handle, as other
  /// servers know them by it. Off hides them and their studysets from the
  /// web and from other servers, and keeps their followers for when it is
  /// switched on again; what other servers have already, they keep. Throws
  /// [NotFoundException] where the instance doesn't federate (`federation`)
  /// and where the caller has no profile (`profile`); switching it off
  /// always goes.
  Future<FederationChoice> choose(Session session, bool isOn) async {
    final person = session.authenticated!.authUserId;
    if (!isOn) {
      // UPDATE "federated_person" SET "pausedAt" = $1
      //   WHERE "authUserId" = $2 AND "pausedAt" IS NULL
      await FederatedPerson.db.updateWhere(
        session,
        columnValues: (t) => [t.pausedAt(clock.now().toUtc())],
        where: (t) => t.authUserId.equals(person) & t.pausedAt.equals(null),
      );
      return await choice(session);
    }
    if (!federatesOn(session.serverpod)) {
      throw NotFoundException(what: 'federation');
    }
    if (await profileOf(session, person) == null) {
      throw NotFoundException(what: 'profile');
    }
    await fixHandle(session, person);
    // INSERT INTO "federated_person" ("authUserId", "actorId", "since")
    //   VALUES (…) ON CONFLICT ("authUserId") DO UPDATE SET "pausedAt" = NULL
    final rows = await session.db.unsafeQuery(
      'INSERT INTO "federated_person" ("authUserId", "actorId", "since") '
      'VALUES (@person, @actor, @now) '
      'ON CONFLICT ("authUserId") DO UPDATE SET "pausedAt" = NULL '
      'RETURNING "actorId"::text',
      parameters: QueryParameters.named({
        'person': person.uuid,
        'actor': const Uuid().v4(),
        'now': clock.now().toUtc(),
      }),
    );
    // Their keys, which take a second or more, so that nobody waits for
    // them as they publish.
    await HalkyoneFederation.of(
      session.serverpod,
    ).prepareActor(session.federation(), rows.single.first! as String);
    return await choice(session);
  }

  /// Who on other servers follows the caller or studysets of theirs, 50 by
  /// address after [after]; nobody where the instance doesn't federate.
  /// Told to nobody else, nor how many they are.
  Future<List<FediverseFollower>> followers(
    Session session, {
    String? after,
  }) async => federatesOn(session.serverpod)
      ? await followersOf(
          session,
          session.authenticated!.authUserId,
          after: after == null ? null : Uri.tryParse(after),
        )
      : const [];

  /// Has [remote], one of [followers], follow neither the caller nor a
  /// studyset of theirs any more. They may follow again: [block] keeps them
  /// from it. Throws a [NotFoundException] (`federation`) where the instance
  /// doesn't federate.
  Future<void> removeFollower(Session session, String remote) async {
    final uri = _federating(session, remote);
    await session.db.transaction(
      (transaction) => removeFollowerOf(
        session,
        session.authenticated!.authUserId,
        uri,
        transaction: transaction,
      ),
    );
  }

  /// Has [remote], one of [followers], follow neither the caller nor a
  /// studyset of theirs any more, and never again until [unblock]. What
  /// everyone can see, they still can. Throws a [NotFoundException] where
  /// the instance doesn't federate (`federation`) or doesn't know them
  /// (`follower`).
  Future<void> block(Session session, String remote) async {
    final uri = _federating(session, remote);
    await blockFollowerOf(session, session.authenticated!.authUserId, uri);
  }

  /// Lets [remote] follow the caller and their studysets again, should they
  /// ask to.
  Future<void> unblock(Session session, String remote) async {
    final person = session.authenticated!.authUserId;
    // DELETE FROM "federation_block" WHERE "authUserId" = $1 AND "remote" = $2
    await FederationBlock.db.deleteWhere(
      session,
      where: (t) => t.authUserId.equals(person) & t.remote.equals(remote),
    );
  }

  /// Whom the caller blocked on other servers, by name.
  Future<List<FediverseBlock>> blocked(Session session) async {
    final person = session.authenticated!.authUserId;
    return [
      // SELECT … FROM "federation_block" WHERE "authUserId" = $1
      //   ORDER BY "name"
      for (final block in await FederationBlock.db.find(
        session,
        where: (t) => t.authUserId.equals(person),
        orderBy: (t) => t.name,
      ))
        FediverseBlock(remote: block.remote, name: block.name),
    ];
  }

  Uri _federating(Session session, String remote) {
    if (!federatesOn(session.serverpod)) {
      throw NotFoundException(what: 'federation');
    }
    return uriOf(remote) ?? (throw NotFoundException(what: 'follower'));
  }
}
