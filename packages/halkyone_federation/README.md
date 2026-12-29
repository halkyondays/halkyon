# halkyone_federation

Federation in pure Dart, for any server: ActivityPub, so that the people of a server
follow, and are followed by, those of Mastodon, Pleroma, Misskey and every other server
speaking it. It knows neither a web framework nor a database: a host gives it a store,
its own actors, and listeners.
[`halkyone_federation_server`](../halkyone_federation_server/README.md) does so for
Serverpod.

## What it does

| | |
|---|---|
| Being found | WebFinger (names on a domain of their own, if wanted), NodeInfo 2.0 and 2.1, actors, their outbox with what is public, how many follow them (never who) |
| Following | `Follow`, `Accept`, `Reject`, `Undo`, both ways, with approval where the host asks for it |
| Sending | any activity, to followers and to single actors, a server's shared inbox once; tried ten times over about two days; what is about one thing in order |
| Taking in | activities whose sender is proven, each once, handed to the host's listeners |
| Proofs | HTTP signatures both as Mastodon's draft ("cavage") and as RFC 9421, whichever the other server knows; object proofs (FEP-8b32, `eddsa-jcs-2022`) on everything sent, and taken for what is passed on |
| Blocking | servers with every name below theirs: not heard, told or asked |
| Going | a deleted actor is announced, answers `410`, and its identifier is never given again |

## Using it

```dart
final server = FederationServer<Context>(
  origin: Uri.parse('https://example.org'), // for good: every address has it
  store: store, // FederationStore<Context>, on the host's database
  actors: actors, // LocalActors<Context>: who is here
  transport: SafeTransport(userAgent: 'Example/1.0 (+https://example.org)'),
  software: Software(name: 'example', version: '1.0'),
  listeners: {
    'Create': (context, received) async {
      final note = received.object; // null unless the sender may speak for it
    },
  },
);

final answer = await server.handle(context, request); // null: not federation's
await server.publish(
  context,
  sender: 'ada-id',
  type: 'Create',
  object: {'id': '${server.addresses.object('1')}', 'type': 'Note', 'content': '<p>Hi</p>'},
  audience: const Audience.public(),
);
await server.deliverDue(run); // from time to time, as `prune`
```

`Context` is whatever the host's code runs in, such as a session with its transaction;
it is handed through untouched. `package:halkyone_federation/testing.dart` has a store in
memory and a network within the test (`MemoryFederationStore`, `TestNetwork`).

## What a host must know

- **Text from elsewhere is untrusted.** `content`, `summary` and names are HTML from
  strangers: sanitise them before showing them.
- **Only `ReceivedActivity.object` is to be believed**, not what else an activity
  carries. Where it is null, `FederationServer.fetch` reads the object from its own
  server.
- **The first activity of an actor makes its keys**, a second or more of RSA:
  `prepareActor` does so beforehand.
- **`SafeTransport` reaches public addresses over HTTPS on port 443 alone**, checked and
  held to after the name is looked up, so that nobody makes the server ask its own
  network. A transport of one's own must do the same.
- **Addresses are for good.** An identifier is an ID, never a name that can change.

## What it leaves out

- JSON-LD is read as Mastodon writes it, with the usual short names, not expanded. A
  server using other names for the same things isn't understood.
- Public activities and actors are served to whoever asks, a blocked server too: requests
  for them needn't be signed ("authorized fetch").
- Nothing limits how much one server sends; a host puts a limit in front.
- Moving an account (`Move`), collection synchronisation (FEP-8fcf) and LD signatures.
- AT Protocol (Bluesky). There is room for it: what is ActivityPub's is in
  `lib/src/activitypub/`, and the keys, signatures, network and blocking know nothing of
  it.

## How it is tested

`dart test`, without a network or database: the specifications' own examples
(draft-cavage-http-signatures-12, RFC 8785, RFC 9421, RFC 9530, FEP-8b32) in
`test/unit/vectors_test.dart`, two servers federating and everything they must refuse in
`federation_test.dart`, and the addresses never asked in `network_test.dart`.

## Licence

BSD-3-Clause (`LICENSE`), so that others can use it. Not on pub.dev yet.
