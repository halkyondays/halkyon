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
| Posting | notes, replies, mentions, hashtags, attachments, likes and boosts, changing and taking them back (`FederationServer.posts`), without writing ActivityStreams; threads in groups, as Lemmy has them ([FEP-1b12](https://w3id.org/fep/1b12)) |
| Sending | any activity, to followers and to single actors, a server's shared inbox once; tried ten times over about two days; what is about one thing in order |
| Taking in | activities whose sender is proven, each once, handed to the host's listeners |
| Proofs | HTTP signatures both as Mastodon's draft ("cavage") and as RFC 9421, whichever the other server knows; object proofs (FEP-8b32, `eddsa-jcs-2022`) on everything sent, and taken for what is passed on |
| Blocking | servers with every name below theirs: not heard, told or asked |
| Reports | what other servers report of somebody or something here (`Flag`), read with `reportOf`; sending them isn't built |
| Reading | what is public, by whoever asks, or with `requiresSignedReads` only by servers that sign for it and aren't blocked |
| Moving | an actor here to another server or from one, its followers with it (`Move`), where both addresses say so |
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

## Posts

```dart
final text = await server.posts.compose(
  context,
  'Hi @bob@example.net, see https://example.org #news', // as somebody typed it
  hashtagPage: (tag) => Uri.parse('https://example.org/tags/$tag'),
);
final note = Note(id: '1', text: text, publishedAt: DateTime.now());
await server.posts.post(context, sender: 'ada-id', note: note, audience: const Audience.public());
```

`compose` escapes what was typed, makes links and looks up who is named, so it asks other
servers and belongs outside a transaction. `documentOf` gives the JSON that
`LocalActors.object` answers for a public note. Mastodon tells somebody of a reply only
where it mentions them too. Keep the address `like` and `boost` return: taking them back
needs it.

A thread in a group, a `Group` among the host's actors, begins with a note of the type
`NoteType.page` with a `title`; it and its replies name the `group`. The group then passes on
to its followers whatever happens in it, here or elsewhere, with `posts.passOn`: the JSON of
`server.activityAt` for what a local actor did, `received.activity.json` for anybody else.
Mastodon looks only at boosts, so the group boosts what begins a thread as well, and its
followers are told of a change or deletion by the writer: `Audience.public(followersOf: {group})`.

On the way in, `received.object` has `html('content')`, `time('published')`, `mentions`
and `hashtags`, and `posts.addressedHere` says which local actors it names.

## Moving

- **From here:** the new account names the old address as an alias, the host has
  `LocalActor.movedTo` say where, then `updateActor` and `moveActor` tell the followers.
  Their servers have them follow the new one. Posts stay where they are.
- **To here:** the host puts the old address into `LocalActor.alsoKnownAs`, which should
  need the person's own word, and the move is started on the old server.
- **Somebody followed from here moves:** their followers here follow the new address once
  that names the old one. `LocalActors.followersMoving` may keep some back, such as who
  blocked the new one, and does it itself where the new address is this server's own.

## What a host must know

- **Text from elsewhere is untrusted.** `content` and `summary` are HTML from strangers.
  `note.html('content')` gives it safe to show in a block element of a page: written anew
  (`cleanHtml`) with paragraphs, lists, quotes, code, emphasis and web links, nothing
  else. `note.text(…)` gives what was sent, such as a name, which is plain text: escape
  it. A page's own Content-Security-Policy is still worth having.
- **One server may send so much and no more**: 1000 activities at once and 300 a minute
  over time, unless `senderLimit` says otherwise. Beyond that it is told to come back
  later (`429`), as others then do by themselves, and the log says so once an hour. The
  limit is by host name and counts in each process's memory: it holds a busy or broken
  server, not somebody with many names, whose servers are to be blocked, nor a flood of
  requests nobody signed, which is the host's or its proxy's to stop (in a Serverpod server, `configure`'s
  `visitorLimit`).
- **Only `ReceivedActivity.object` is to be believed**, not what else an activity
  carries. Where it is null, `FederationServer.fetch` reads the object from its own
  server.
- **Followers are counted for everyone** in an actor's `followers` and `following`, though
  never listed, unless its `LocalActor.tellsCounts` is false.
- **The first activity of an actor makes its keys**, a second or more of RSA:
  `prepareActor` does so beforehand.
- **Keys that are lost or that somebody else got hold of are replaced**: `replaceKeys` gives
  one actor new ones, without reading the old, and tells its followers, who stay.
  `actorsWithKeys` lists everyone it may be needed for, the server's own actor among them.
  A server that hears nothing from the actor goes on believing the old keys for a while.
- **`SafeTransport` reaches public addresses over HTTPS on port 443 alone**, checked and
  held to after the name is looked up, so that nobody makes the server ask its own
  network. A transport of one's own must do the same.
- **Addresses are for good.** An identifier is an ID, never a name that can change.

## What it leaves out

- JSON-LD is read as Mastodon writes it, with the usual short names, not expanded. A
  server using other names for the same things isn't understood.
- Unless `requiresSignedReads` is set, a blocked server can still read what is public. With
  it, servers that don't sign what they ask for see nothing, and a blocked one may still
  read through another name of its own.
- Collection synchronisation (FEP-8fcf) and LD signatures.
- AT Protocol (Bluesky). There is room for it: what is ActivityPub's is in
  `lib/src/activitypub/`, and the keys, signatures, network and blocking know nothing of
  it.

## How it is tested

`dart test`, without a network or database: the specifications' own examples
(draft-cavage-http-signatures-12, RFC 8785, RFC 9421, RFC 9530, FEP-8b32) in
`test/unit/vectors_test.dart`, two servers federating and everything they must refuse in
`federation_test.dart`, posts in
`posts_test.dart`, moves in `moving_test.dart`, signed reading in `signed_reads_test.dart`,
the addresses never asked in `network_test.dart`, and what
strangers' HTML must not do in `clean_html_test.dart`, random markup read back by a
browser's rules among it.

## Licence

BSD-3-Clause (`LICENSE`), so that others can use it. Not on pub.dev yet.
