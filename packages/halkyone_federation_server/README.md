# halkyone_federation (Serverpod module)

[`halkyone_federation`](../halkyone_federation/README.md) for a Serverpod server: its
tables, its web routes and the worker that delivers. It depends on nothing else of
Halkyon's. Halkyon's own server includes it: `apps/halkyon/halkyone_halkyon_server/lib/src/federation/`.

## Including it

1. Add `halkyone_federation_server` to the server's `pubspec.yaml` and
   `halkyone_federation_client` to its client package's (Serverpod wants one for every
   module; it has nothing to call), then `serverpod --no-analytics generate` and
   `create-migration`.
2. Set the password `federationKey` (`SERVERPOD_PASSWORD_federationKey`), at least 32
   random characters. The actors' private keys are sealed under it. **Back it up with the
   database**: without it nothing can be sent until every actor has new keys
   ([Lost or stolen keys](#lost-or-stolen-keys)).
3. In `server.dart`:

```dart
import 'package:halkyone_federation_server/federation.dart';

final federation = HalkyoneFederation.configure(
  pod,
  origin: Uri.parse('https://example.org'), // for good: every address has it
  accountDomain: 'example.org', // what comes after @ada@
  actors: MyActors(),
  software: Software(name: 'example', version: '1.0'),
  listeners: {'Create': onCreate},
);
addFederationRoutes(pod);
await pod.start();
final worker = FederationWorker.start(pod); // worker.stop() before the pod's shutdown
```

`MyActors` extends `LocalActors<FederationContext>`: who is here, whom each lets follow,
and the public objects by their ID. `FederationContext` is a session and a transaction;
pass both to your queries:

```dart
Future<void> onCreate(FederationContext context, ReceivedActivity received) async {
  final note = received.object;
  if (note != null && note.type == 'Note') {
    await Post.db.insertRow(
      context.session,
      Post(by: '${received.senderId}', html: note.html('content') ?? ''),
      transaction: context.transaction,
    );
  }
}
```

`note.html` is safe to show, `note.text` is what the stranger sent. How much one server may
send is `configure`'s `senderLimit`, counted by each process for itself; what it means is in
[`halkyone_federation`'s README](../halkyone_federation/README.md#what-a-host-must-know).

Most requests prove nothing, and `senderLimit` doesn't count those. `configure`'s
`visitorLimit` does, by whoever the host says is asking. There is none by default: behind a
proxy every connection is the proxy's, and only the host knows which header its proxy sets.

```dart
visitorLimit: VisitorLimit(
  const SenderLimit(burst: 600, perMinute: 300),
  visitorOf: (session) => addressOf(session), // yours to write
),
```

Every read counts, signed or not, and every activity that isn't taken in; one that is counts
for its server alone. `VisitorLimit.hold` does the same for routes of the host's own.

`federation.posts` writes notes, replies, likes and boosts, `requiresSignedReads` keeps blocked
servers from reading what is public, and accounts can move here and away: see
[Posts](../halkyone_federation/README.md#posts) and
[Moving](../halkyone_federation/README.md#moving) there.

What a listener writes and that the activity was received hold together: where it throws,
neither does, the sender gets a 500 and tries again. So does what the host sends:

```dart
await session.db.transaction((transaction) async {
  await Post.db.insertRow(session, post, transaction: transaction);
  await federation.publish(
    session.federation(transaction), // sent if and only if the transaction holds
    sender: '$authUserId',
    type: 'Create',
    object: noteOf(post), // or federation.posts.post(…, note: Note(…))
    audience: const Audience.public(),
  );
});
```

The proxy in front hands `/.well-known/webfinger`, `/.well-known/nodeinfo`, `/nodeinfo/*`
and `/ap/*` of `origin`'s host to the pod's **web server**, with the `Host` and signature
headers as they came (Caddy's `reverse_proxy` does). Where `accountDomain` is another
domain, its `/.well-known/webfinger` leads there too.

When a person goes, call `deleteActor` in the same transaction as their deletion: other
servers are told, and asked to delete what they have.

## Lost or stolen keys

Where `federationKey` is lost, set a new one. Where it, or an actor's own key, may be in
somebody else's hands, set a new one too. Then give everyone new keys, once:

```dart
final context = session.federation();
for (final identifier in await federation.actorsWithKeys(context)) {
  await federation.replaceKeys(context, identifier); // a second or more each
}
```

The followers stay and are told. Changing `federationKey` alone replaces nothing: the old
keys then can't be opened, and nothing goes out until they are replaced.

## Tables

All of them `serverOnly`; none is in the client.

| Table | What it keeps | Until |
|---|---|---|
| `federation_identity` | each local actor's keys, sealed (XChaCha20-Poly1305) and bound to their row | for good; the keys go once the actor is deleted and has told so |
| `federation_blocked_domain` | the servers blocked | unblocked |
| `activitypub_remote_actor` | actors of other servers as last read | 30 days after, where nobody follows either way |
| `activitypub_follower`, `activitypub_following` | who follows whom, or asked to | either goes, or the server is blocked |
| `activitypub_activity` | what local actors sent, signed | taken back; what isn't public, once delivered |
| `activitypub_delivery` | what is still on its way, by inbox | delivered or given up |
| `activitypub_received` | the addresses of what came in, so that it counts once | 30 days |

Remote actors are people's data (name, picture, biography, as they published it): an
instance's privacy page should say that it keeps them.

Several processes may each run a `FederationWorker`: a delivery is claimed with
`FOR UPDATE SKIP LOCKED` for five minutes, so no two take it and none is lost with its
process. The module needs PostgreSQL, not SQLite.

## Developing it

`serverpod --no-analytics generate` after changing a model, `create-migration` after
changing a table. `dart test` starts Serverpod's embedded PostgreSQL and a second server
beside the pod, and federates between them over HTTP. It reads `config/passwords.yaml`
(git-ignored) with throwaway values under `test:` for `database`, `serviceSecret` and
`federationKey`, or takes them from the environment as CI does.

## Licence

BSD-3-Clause (`LICENSE`), as the protocols and the generated client package, so that others
can use it. Serverpod's core, which it depends on and every Serverpod server runs, is under
the Server Side Public License 1.0. Not on pub.dev yet.
