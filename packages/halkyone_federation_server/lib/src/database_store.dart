import 'dart:convert';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart' as crypto;
import 'package:halkyone_federation/halkyone_federation.dart';
import 'package:halkyone_federation_server/src/federation_context.dart';
import 'package:halkyone_federation_server/src/generated/protocol.dart';
import 'package:halkyone_federation_server/src/key_sealing.dart';
import 'package:serverpod/serverpod.dart';

/// A [FederationStore] in the pod's PostgreSQL database.
final class DatabaseFederationStore
    implements FederationStore<FederationContext> {
  DatabaseFederationStore(this._sealing);

  final KeySealing _sealing;

  /// Runs [action] in a transaction, or, within one, up to a savepoint: what
  /// it wrote goes where it throws, though the host goes on.
  @override
  Future<R> atomically<R>(
    FederationContext context,
    Future<R> Function(FederationContext context) action,
  ) async {
    final (:session, :transaction) = context;
    if (transaction == null) {
      return await session.db.transaction(
        (transaction) => action(session.federation(transaction)),
      );
    }
    final savepoint = await transaction.createSavepoint();
    try {
      final result = await action(context);
      await savepoint.release();
      return result;
    } on Object {
      await savepoint.rollback();
      rethrow;
    }
  }

  static Future<DatabaseResult> _query(
    FederationContext context,
    String sql,
    Map<String, Object?> parameters,
  ) => context.session.db.unsafeQuery(
    sql,
    parameters: QueryParameters.named(parameters),
    transaction: context.transaction,
  );

  /// [moment] as the columns hold it, UTC without saying so, for a `CAST(…
  /// AS timestamp)` in a query of our own.
  static String _timestamp(DateTime moment) =>
      moment.toUtc().toIso8601String().replaceFirst('Z', '');

  // Local actors.

  static const _rsa = 'rsa';
  static const _ed25519 = 'ed25519';

  @override
  Future<ActorIdentity?> identity(
    FederationContext context,
    String identifier,
  ) async {
    final row = await FederationIdentity.db.findFirstRow(
      context.session,
      where: (t) => t.identifier.equals(identifier),
      transaction: context.transaction,
    );
    if (row == null) {
      return null;
    }
    final isDeleted = row.deletedAt != null;
    final (rsaKey, ed25519Key) = (row.rsaKey, row.ed25519Key);
    if (rsaKey == null || ed25519Key == null) {
      return (keys: null, isDeleted: isDeleted);
    }
    return (
      keys: (
        rsaPem: utf8.decode(
          await _sealing.open(rsaKey, identifier: identifier, kind: _rsa),
        ),
        ed25519Seed: await _sealing.open(
          ed25519Key,
          identifier: identifier,
          kind: _ed25519,
        ),
      ),
      isDeleted: isDeleted,
    );
  }

  @override
  Future<ActorIdentity> addIdentity(
    FederationContext context,
    String identifier,
    ActorKeys keys,
  ) async {
    final sealed = await _sealed(identifier, keys);
    await FederationIdentity.db.insert(
      context.session,
      [
        FederationIdentity(
          identifier: identifier,
          rsaKey: sealed.rsa,
          ed25519Key: sealed.ed25519,
          createdAt: clock.now(),
        ),
      ],
      ignoreConflicts: true,
      transaction: context.transaction,
    );
    return (await identity(context, identifier))!;
  }

  Future<({ByteData rsa, ByteData ed25519})> _sealed(
    String identifier,
    ActorKeys keys,
  ) async => (
    rsa: await _sealing.seal(
      utf8.encode(keys.rsaPem),
      identifier: identifier,
      kind: _rsa,
    ),
    ed25519: await _sealing.seal(
      keys.ed25519Seed,
      identifier: identifier,
      kind: _ed25519,
    ),
  );

  @override
  Future<bool> replaceKeys(
    FederationContext context,
    String identifier,
    ActorKeys keys,
  ) async {
    final sealed = await _sealed(identifier, keys);
    // UPDATE "federation_identity" SET "rsaKey" = $1, "ed25519Key" = $2
    //   WHERE "identifier" = $3 AND "deletedAt" IS NULL
    final replaced = await FederationIdentity.db.updateWhere(
      context.session,
      columnValues: (t) => [
        t.rsaKey(sealed.rsa),
        t.ed25519Key(sealed.ed25519),
      ],
      where: (t) => t.identifier.equals(identifier) & t.deletedAt.equals(null),
      transaction: context.transaction,
    );
    return replaced.isNotEmpty;
  }

  @override
  Future<Set<String>> identifiers(FederationContext context) async => {
    for (final row in await FederationIdentity.db.find(
      context.session,
      where: (t) => t.deletedAt.equals(null),
      transaction: context.transaction,
    ))
      row.identifier,
  };

  @override
  Future<void> deleteIdentity(
    FederationContext context,
    String identifier, {
    required String last,
  }) async {
    final (:session, :transaction) = context;
    await FederationIdentity.db.updateWhere(
      session,
      columnValues: (t) => [t.deletedAt(clock.now())],
      where: (t) => t.identifier.equals(identifier),
      transaction: transaction,
    );
    await ActivityPubFollower.db.deleteWhere(
      session,
      where: (t) => t.identifier.equals(identifier),
      transaction: transaction,
    );
    await ActivityPubFollowing.db.deleteWhere(
      session,
      where: (t) => t.identifier.equals(identifier),
      transaction: transaction,
    );
    await ActivityPubActivity.db.deleteWhere(
      session,
      where: (t) => t.sender.equals(identifier) & t.name.notEquals(last),
      transaction: transaction,
    );
  }

  // Actors of other servers.

  static Future<ActivityPubRemoteActor?> _remoteActor(
    FederationContext context,
    Uri id,
  ) => ActivityPubRemoteActor.db.findFirstRow(
    context.session,
    where: (t) => t.uri.equals('$id'),
    transaction: context.transaction,
  );

  @override
  Future<CachedActor?> remoteActor(FederationContext context, Uri id) async {
    final row = await _remoteActor(context, id);
    final actor = row == null
        ? null
        : RemoteActor.parse(
            jsonDecode(row.document) as Map<String, Object?>,
          );
    return actor == null ? null : (actor: actor, fetchedAt: row!.fetchedAt);
  }

  @override
  Future<void> saveRemoteActor(
    FederationContext context,
    RemoteActor actor, {
    required DateTime fetchedAt,
  }) => ActivityPubRemoteActor.db.upsertRow(
    context.session,
    ActivityPubRemoteActor(
      uri: '${actor.id}',
      host: actor.id.host,
      document: jsonEncode(actor.json),
      inbox: '${actor.inbox}',
      sharedInbox: actor.sharedInbox?.toString(),
      fetchedAt: fetchedAt,
    ),
    conflictColumns: (t) => [t.uri],
    updateColumns: (t) => [t.document, t.inbox, t.sharedInbox, t.fetchedAt],
    transaction: context.transaction,
  );

  @override
  Future<void> expireRemoteActor(FederationContext context, Uri id) =>
      ActivityPubRemoteActor.db.updateWhere(
        context.session,
        columnValues: (t) => [t.fetchedAt(DateTime.utc(1970))],
        where: (t) => t.uri.equals('$id'),
        transaction: context.transaction,
      );

  @override
  Future<void> forgetRemoteActor(FederationContext context, Uri id) =>
      ActivityPubRemoteActor.db.deleteWhere(
        context.session,
        where: (t) => t.uri.equals('$id'),
        transaction: context.transaction,
      );

  static Future<UuidValue> _knownActor(
    FederationContext context,
    Uri id,
  ) async =>
      (await _remoteActor(context, id))?.id ??
      (throw StateError('$id is not known.'));

  // Who follows local actors.

  static final _withRemoteActor = ActivityPubRemoteActor.include();

  static Follow _follower(ActivityPubFollower row) => Follow(
    identifier: row.identifier,
    remote: Uri.parse(row.remoteActor!.uri),
    activity: Uri.parse(row.activity),
    isAccepted: row.isAccepted,
  );

  static Future<Follow?> _followerWhere(
    FederationContext context,
    WhereExpressionBuilder<ActivityPubFollowerTable> where,
  ) async => switch (await ActivityPubFollower.db.findFirstRow(
    context.session,
    where: where,
    include: ActivityPubFollower.include(remoteActor: _withRemoteActor),
    transaction: context.transaction,
  )) {
    null => null,
    final row => _follower(row),
  };

  @override
  Future<Follow?> follower(
    FederationContext context,
    String identifier,
    Uri remote,
  ) => _followerWhere(
    context,
    (t) =>
        t.identifier.equals(identifier) & t.remoteActor.uri.equals('$remote'),
  );

  @override
  Future<Follow?> followerByActivity(
    FederationContext context,
    Uri activity,
    Uri remote,
  ) => _followerWhere(
    context,
    (t) => t.activity.equals('$activity') & t.remoteActor.uri.equals('$remote'),
  );

  @override
  Future<void> saveFollower(FederationContext context, Follow follow) async {
    await ActivityPubFollower.db.upsertRow(
      context.session,
      ActivityPubFollower(
        identifier: follow.identifier,
        remoteActorId: await _knownActor(context, follow.remote),
        activity: '${follow.activity}',
        isAccepted: follow.isAccepted,
        createdAt: clock.now(),
      ),
      conflictColumns: (t) => [t.identifier, t.remoteActorId],
      updateColumns: (t) => [t.activity, t.isAccepted],
      transaction: context.transaction,
    );
  }

  @override
  Future<void> removeFollower(
    FederationContext context,
    String identifier,
    Uri remote,
  ) async {
    final actor = await _remoteActor(context, remote);
    if (actor != null) {
      await ActivityPubFollower.db.deleteWhere(
        context.session,
        where: (t) =>
            t.identifier.equals(identifier) & t.remoteActorId.equals(actor.id),
        transaction: context.transaction,
      );
    }
  }

  @override
  Future<List<Follow>> followers(
    FederationContext context,
    String identifier, {
    required bool isAccepted,
    required int limit,
    Uri? after,
  }) async => [
    for (final row in await ActivityPubFollower.db.find(
      context.session,
      where: (t) {
        final wanted =
            t.identifier.equals(identifier) & t.isAccepted.equals(isAccepted);
        return after == null ? wanted : wanted & (t.remoteActor.uri > '$after');
      },
      orderBy: (t) => t.remoteActor.uri,
      limit: limit,
      include: ActivityPubFollower.include(remoteActor: _withRemoteActor),
      transaction: context.transaction,
    ))
      _follower(row),
  ];

  @override
  Future<List<FollowerOfSome>> followersOfSome(
    FederationContext context,
    Set<String> identifiers, {
    required int limit,
    Uri? after,
  }) async => [
    for (final [document, follows] in await _query(
      context,
      '''
SELECT a."document", array_agg(f."identifier")
FROM "activitypub_follower" f
JOIN "activitypub_remote_actor" a ON a."id" = f."remoteActorId"
WHERE f."identifier" = ANY(@identifiers) AND f."isAccepted"
  AND (@after::text IS NULL OR a."uri" > @after)
GROUP BY a."id"
ORDER BY a."uri"
LIMIT @limit
''',
      {
        'identifiers': [...identifiers],
        'after': after?.toString(),
        'limit': limit,
      },
    ))
      if (RemoteActor.parse(
            jsonDecode(document! as String) as Map<String, Object?>,
          )
          case final actor?)
        (actor: actor, follows: {...(follows! as List).cast<String>()}),
  ];

  @override
  Future<int> followerCount(FederationContext context, String identifier) =>
      ActivityPubFollower.db.count(
        context.session,
        where: (t) =>
            t.identifier.equals(identifier) & t.isAccepted.equals(true),
        transaction: context.transaction,
      );

  @override
  Future<Set<Uri>> followerInboxes(
    FederationContext context,
    String identifier,
  ) async => {
    for (final row in await _query(
      context,
      '''
SELECT DISTINCT coalesce(a."sharedInbox", a."inbox")
FROM "activitypub_follower" f
JOIN "activitypub_remote_actor" a ON a."id" = f."remoteActorId"
WHERE f."identifier" = @identifier AND f."isAccepted"
''',
      {'identifier': identifier},
    ))
      Uri.parse(row.first as String),
  };

  // Whom local actors follow.

  static Future<Follow?> _followingWhere(
    FederationContext context,
    WhereExpressionBuilder<ActivityPubFollowingTable> where,
  ) async => switch (await ActivityPubFollowing.db.findFirstRow(
    context.session,
    where: where,
    include: ActivityPubFollowing.include(remoteActor: _withRemoteActor),
    transaction: context.transaction,
  )) {
    null => null,
    final row => Follow(
      identifier: row.identifier,
      remote: Uri.parse(row.remoteActor!.uri),
      activity: Uri.parse(row.activity),
      isAccepted: row.isAccepted,
    ),
  };

  @override
  Future<Follow?> following(
    FederationContext context,
    String identifier,
    Uri remote,
  ) => _followingWhere(
    context,
    (t) =>
        t.identifier.equals(identifier) & t.remoteActor.uri.equals('$remote'),
  );

  @override
  Future<Follow?> followingByActivity(
    FederationContext context,
    Uri activity,
  ) => _followingWhere(context, (t) => t.activity.equals('$activity'));

  @override
  Future<void> saveFollowing(FederationContext context, Follow follow) async {
    await ActivityPubFollowing.db.upsertRow(
      context.session,
      ActivityPubFollowing(
        identifier: follow.identifier,
        remoteActorId: await _knownActor(context, follow.remote),
        activity: '${follow.activity}',
        isAccepted: follow.isAccepted,
        createdAt: clock.now(),
      ),
      conflictColumns: (t) => [t.identifier, t.remoteActorId],
      updateColumns: (t) => [t.activity, t.isAccepted],
      transaction: context.transaction,
    );
  }

  @override
  Future<void> removeFollowing(
    FederationContext context,
    String identifier,
    Uri remote,
  ) async {
    final actor = await _remoteActor(context, remote);
    if (actor != null) {
      await ActivityPubFollowing.db.deleteWhere(
        context.session,
        where: (t) =>
            t.identifier.equals(identifier) & t.remoteActorId.equals(actor.id),
        transaction: context.transaction,
      );
    }
  }

  @override
  Future<Set<String>> localFollowersOf(
    FederationContext context,
    Uri remote,
  ) async => {
    for (final row in await ActivityPubFollowing.db.find(
      context.session,
      where: (t) =>
          t.remoteActor.uri.equals('$remote') & t.isAccepted.equals(true),
      transaction: context.transaction,
    ))
      row.identifier,
  };

  @override
  Future<int> followingCount(FederationContext context, String identifier) =>
      ActivityPubFollowing.db.count(
        context.session,
        where: (t) =>
            t.identifier.equals(identifier) & t.isAccepted.equals(true),
        transaction: context.transaction,
      );

  @override
  Future<Set<Uri>> followedBy(
    FederationContext context,
    String identifier,
  ) async => {
    for (final row in await ActivityPubFollowing.db.find(
      context.session,
      where: (t) => t.identifier.equals(identifier),
      include: ActivityPubFollowing.include(remoteActor: _withRemoteActor),
      transaction: context.transaction,
    ))
      Uri.parse(row.remoteActor!.uri),
  };

  // Activities.

  @override
  Future<bool> addReceived(
    FederationContext context,
    Uri activity, {
    required String inbox,
    required DateTime now,
    bool isPassedOn = false,
  }) async {
    if (isPassedOn &&
        await ActivityPubReceived.db.count(
              context.session,
              where: (t) => t.activity.equals('$activity'),
              transaction: context.transaction,
            ) >
            0) {
      return false;
    }
    // Where another request is taking the same one in, this waits for it, and
    // takes it itself should the other fail.
    final added = await ActivityPubReceived.db.insert(
      context.session,
      [
        ActivityPubReceived(
          activity: '$activity',
          inbox: inbox,
          receivedAt: now,
        ),
      ],
      ignoreConflicts: true,
      transaction: context.transaction,
    );
    return added.isNotEmpty;
  }

  @override
  Future<void> addOutgoing(
    FederationContext context,
    OutgoingActivity activity, {
    required Iterable<DeliveryTarget> targets,
    required DateTime now,
    String? orderingKey,
  }) => atomically(context, (context) async {
    final row = await ActivityPubActivity.db.insertRow(
      context.session,
      ActivityPubActivity(
        name: activity.id,
        sender: activity.sender,
        document: jsonEncode(activity.json),
        isPublic: activity.isPublic,
        object: activity.object?.toString(),
        createdAt: now,
      ),
      transaction: context.transaction,
    );
    final order = orderingKey == null
        ? null
        : '${crypto.sha256.convert(utf8.encode(orderingKey))}';
    await ActivityPubDelivery.db.insert(
      context.session,
      [
        for (final target in targets)
          switch (target) {
            ToInbox(inbox: final uri) ||
            ToActor(actor: final uri) => ActivityPubDelivery(
              activityId: row.id!,
              target: '$uri',
              isActor: target is ToActor,
              host: uri.host,
              orderingKey: order,
              attempts: 0,
              dueAt: now,
            ),
          },
      ],
      transaction: context.transaction,
    );
  });

  static OutgoingActivity _activity(ActivityPubActivity row) =>
      OutgoingActivity(
        id: row.name,
        sender: row.sender,
        json: jsonDecode(row.document) as Map<String, Object?>,
        isPublic: row.isPublic,
        object: row.object == null ? null : Uri.parse(row.object!),
      );

  @override
  Future<OutgoingActivity?> publicActivity(
    FederationContext context,
    String id,
  ) async {
    final row = await ActivityPubActivity.db.findFirstRow(
      context.session,
      where: (t) => t.name.equals(id) & t.isPublic.equals(true),
      transaction: context.transaction,
    );
    if (row == null) {
      return null;
    }
    final isSenderDeleted = await FederationIdentity.db.count(
      context.session,
      where: (t) =>
          t.identifier.equals(row.sender) & t.deletedAt.notEquals(null),
      transaction: context.transaction,
    );
    return isSenderDeleted > 0 ? null : _activity(row);
  }

  @override
  Future<List<OutgoingActivity>> outbox(
    FederationContext context,
    String sender, {
    required int limit,
    String? before,
  }) async => [
    for (final row in await ActivityPubActivity.db.find(
      context.session,
      where: (t) {
        final public = t.sender.equals(sender) & t.isPublic.equals(true);
        return before == null ? public : public & (t.name < before);
      },
      orderBy: (t) => t.name.desc(),
      limit: limit,
      transaction: context.transaction,
    ))
      _activity(row),
  ];

  @override
  Future<int> outboxCount(FederationContext context, String sender) =>
      ActivityPubActivity.db.count(
        context.session,
        where: (t) => t.sender.equals(sender) & t.isPublic.equals(true),
        transaction: context.transaction,
      );

  @override
  Future<void> forgetActivities(
    FederationContext context,
    String sender, {
    Uri? object,
    String? id,
  }) async {
    if (object == null && id == null) {
      return;
    }
    await ActivityPubActivity.db.deleteWhere(
      context.session,
      where: (t) =>
          t.sender.equals(sender) &
          switch ((object, id)) {
            (final object?, final id?) =>
              t.object.equals('$object') | t.name.equals(id),
            (final object?, null) => t.object.equals('$object'),
            (null, _) => t.name.equals(id),
          },
      transaction: context.transaction,
    );
  }

  // Deliveries.

  @override
  Future<List<Delivery>> claimDeliveries(
    FederationContext context, {
    required DateTime now,
    required Duration lease,
    required int limit,
  }) async {
    // A row another worker is claiming at this moment is skipped, and one it
    // has claimed is no longer due. An earlier delivery holds later ones
    // with its ordering key back until it is done.
    final claimed = await _query(
      context,
      '''
WITH due AS MATERIALIZED (
  SELECT d."id"
  FROM "activitypub_delivery" d
  WHERE d."dueAt" <= CAST(@now AS timestamp)
    AND NOT EXISTS (
      SELECT 1
      FROM "activitypub_delivery" earlier
      WHERE earlier."orderingKey" = d."orderingKey"
        AND earlier."target" = d."target"
        AND earlier."id" < d."id"
    )
  ORDER BY d."dueAt", d."id"
  LIMIT @limit
  FOR UPDATE OF d SKIP LOCKED
)
UPDATE "activitypub_delivery" d
SET "dueAt" = CAST(@until AS timestamp)
FROM due, "activitypub_activity" a
WHERE d."id" = due."id" AND a."id" = d."activityId"
RETURNING d."id", a."sender", a."document", d."target", d."isActor", d."attempts"
''',
      {
        'now': _timestamp(now),
        'until': _timestamp(now.add(lease)),
        'limit': limit,
      },
    );
    return [
      for (final [
            id as int,
            sender as String,
            document as String,
            target as String,
            isActor as bool,
            attempts as int,
          ]
          in claimed)
        Delivery(
          id: id,
          sender: sender,
          json: jsonDecode(document) as Map<String, Object?>,
          target: isActor
              ? ToActor(Uri.parse(target))
              : ToInbox(Uri.parse(target)),
          attempts: attempts,
        ),
    ];
  }

  @override
  Future<void> finishDelivery(FederationContext context, Delivery delivery) =>
      ActivityPubDelivery.db.deleteWhere(
        context.session,
        where: (t) => t.id.equals(delivery.id as int),
        transaction: context.transaction,
      );

  @override
  Future<void> retryDelivery(
    FederationContext context,
    Delivery delivery,
    DateTime at,
  ) => ActivityPubDelivery.db.updateWhere(
    context.session,
    columnValues: (t) => [t.dueAt(at), t.attempts(delivery.attempts + 1)],
    where: (t) => t.id.equals(delivery.id as int),
    transaction: context.transaction,
  );

  // Blocked servers.

  @override
  Future<Set<String>> blockedAmong(
    FederationContext context,
    Set<String> domains,
  ) async => {
    for (final row in await FederationBlockedDomain.db.find(
      context.session,
      where: (t) => t.domain.inSet(domains),
      transaction: context.transaction,
    ))
      row.domain,
  };

  @override
  Future<List<String>> blockedDomains(FederationContext context) async => [
    for (final row in await FederationBlockedDomain.db.find(
      context.session,
      orderBy: (t) => t.domain,
      transaction: context.transaction,
    ))
      row.domain,
  ];

  @override
  Future<void> blockDomain(FederationContext context, String domain) =>
      atomically(context, (context) async {
        final (:session, :transaction) = context;
        await FederationBlockedDomain.db.insert(
          session,
          [FederationBlockedDomain(domain: domain, createdAt: clock.now())],
          ignoreConflicts: true,
          transaction: transaction,
        );
        // A domain has no character LIKE reads as another.
        await ActivityPubRemoteActor.db.deleteWhere(
          session,
          where: (t) => t.host.equals(domain) | t.host.like('%.$domain'),
          transaction: transaction,
        );
        await ActivityPubDelivery.db.deleteWhere(
          session,
          where: (t) => t.host.equals(domain) | t.host.like('%.$domain'),
          transaction: transaction,
        );
      });

  @override
  Future<void> unblockDomain(FederationContext context, String domain) =>
      FederationBlockedDomain.db.deleteWhere(
        context.session,
        where: (t) => t.domain.equals(domain),
        transaction: context.transaction,
      );

  @override
  Future<void> prune(
    FederationContext context, {
    required DateTime receivedBefore,
    required DateTime actorsBefore,
  }) async {
    await ActivityPubReceived.db.deleteWhere(
      context.session,
      where: (t) => t.receivedAt < receivedBefore,
      transaction: context.transaction,
    );
    await _query(context, '''
DELETE FROM "activitypub_activity" a
WHERE NOT a."isPublic" AND NOT EXISTS (
  SELECT 1 FROM "activitypub_delivery" d WHERE d."activityId" = a."id"
)
''', const {});
    await _query(context, '''
UPDATE "federation_identity" i
SET "rsaKey" = NULL, "ed25519Key" = NULL
WHERE i."deletedAt" IS NOT NULL AND i."rsaKey" IS NOT NULL AND NOT EXISTS (
  SELECT 1 FROM "activitypub_activity" a WHERE a."sender" = i."identifier"
)
''', const {});
    await _query(
      context,
      '''
DELETE FROM "activitypub_remote_actor" r
WHERE r."fetchedAt" < CAST(@before AS timestamp)
  AND NOT EXISTS (
    SELECT 1 FROM "activitypub_follower" f WHERE f."remoteActorId" = r."id"
  )
  AND NOT EXISTS (
    SELECT 1 FROM "activitypub_following" f WHERE f."remoteActorId" = r."id"
  )
''',
      {'before': _timestamp(actorsBefore)},
    );
  }
}
