import 'package:clock/clock.dart';
import 'package:halkyone_federation/src/activitypub/addresses.dart';
import 'package:halkyone_federation/src/activitypub/discovery.dart';
import 'package:halkyone_federation/src/activitypub/documents.dart';
import 'package:halkyone_federation/src/activitypub/federation_client.dart';
import 'package:halkyone_federation/src/activitypub/follows.dart';
import 'package:halkyone_federation/src/activitypub/identities.dart';
import 'package:halkyone_federation/src/activitypub/inbox.dart';
import 'package:halkyone_federation/src/activitypub/local_actors.dart';
import 'package:halkyone_federation/src/activitypub/outbox.dart';
import 'package:halkyone_federation/src/activitypub/posts.dart';
import 'package:halkyone_federation/src/activitypub/remote_actors.dart';
import 'package:halkyone_federation/src/activitypub/senders.dart';
import 'package:halkyone_federation/src/activitypub/store.dart';
import 'package:halkyone_federation/src/net/http_message.dart';
import 'package:halkyone_federation/src/net/sender_limit.dart';
import 'package:halkyone_federation/src/net/transport.dart';

/// The largest request body taken: Mastodon's own limit.
const maxInboxBytes = 1024 * 1024;

/// How many activities a page of an outbox shows.
const _outboxPage = 20;

/// A server's side of ActivityPub: what others ask of it, what they send it,
/// and what its own actors send. A host gives it a [FederationStore], its
/// [LocalActors] and listeners, answers requests with [handle], and calls
/// [deliverDue] and [prune] from time to time. [C] is what the host's own
/// code runs in, handed through to all of them.
final class FederationServer<C>({
  required Uri origin,
  required final FederationStore<C> _store,
  required final LocalActors<C> _actors,
  required FederationTransport transport,

  /// What it says of its software.
  required final Software software,
  String? accountDomain,

  /// Whether anyone may have an account, as it tells others.
  final bool isOpenToSignUps = false,

  /// Whether only who signs for it, and isn't blocked, is given actors,
  /// posts and collections ("authorized fetch", Mastodon's "secure mode").
  /// Without it a block keeps nobody from reading what is public. With it,
  /// servers that don't sign what they ask for see nothing of this one.
  final bool requiresSignedReads = false,
  Map<String, ActivityListener<C>> listeners = const {},
  void Function(C context, String message)? log,
  Duration signatureWindow = const Duration(minutes: 65),
  SenderLimit? senderLimit = const SenderLimit(),
}) {
  /// [origin] is where the server is reached, `https://example.org`, for
  /// good. [accountDomain] is what comes after the `@` of its actors' names,
  /// its host unless given; that domain must answer
  /// `/.well-known/webfinger` with this server's. [senderLimit] is how much one
  /// server may send; null for any amount.
  this {
    if (!origin.isScheme('https') ||
        origin.host.isEmpty ||
        origin.userInfo.isNotEmpty ||
        !const {'', '/'}.contains(origin.path) ||
        origin.hasQuery ||
        origin.hasFragment) {
      throw ArgumentError.value(origin, 'origin', 'Not https://<host>');
    }
    final client = FederationClient(transport);
    final onLog = log ?? (_, _) {};
    _client = client;
    _identities = Identities(addresses: addresses, store: _store);
    _remoteActors = RemoteActors(
      addresses: addresses,
      store: _store,
      client: client,
      identities: _identities,
    );
    _outbox = Outbox(
      addresses: addresses,
      store: _store,
      client: client,
      identities: _identities,
      remoteActors: _remoteActors,
      log: onLog,
    );
    _senders = Senders(
      remoteActors: _remoteActors,
      signatureWindow: signatureWindow,
      limit: senderLimit,
    );
    _follows = Follows(
      addresses: addresses,
      store: _store,
      actors: _actors,
      remoteActors: _remoteActors,
      outbox: _outbox,
      senders: _senders,
    );
    posts = Posts(
      addresses: addresses,
      actors: _actors,
      outbox: _outbox,
      accountDomain: this.accountDomain,
      find: findActor,
    );
    _inbox = Inbox(
      store: _store,
      remoteActors: _remoteActors,
      follows: _follows,
      listeners: listeners,
      log: onLog,
      senders: _senders,
    );
  }

  /// Where everything it federates is.
  final FederationAddresses addresses = FederationAddresses(origin);

  /// What comes after the `@` of its actors' names.
  final String accountDomain = (accountDomain ?? authorityOf(origin))
      .toLowerCase();

  /// Posts, likes and boosts, for hosts that don't write ActivityStreams
  /// themselves.
  late final Posts<C> posts;

  late final FederationClient _client;
  late final Identities<C> _identities;
  late final RemoteActors<C> _remoteActors;
  late final Outbox<C> _outbox;
  late final Senders<C> _senders;
  late final Follows<C> _follows;
  late final Inbox<C> _inbox;

  /// Told whenever something new waits for [deliverDue], possibly before the
  /// host's transaction holds.
  set onDeliveriesQueued(void Function()? listener) =>
      _outbox.onQueued = listener;

  // What this server's actors do.

  /// Has the local actor [sender] do [type] (`Create`, `Update`, `Delete`,
  /// `Announce`, `Like`, `Undo`, …) to [object], ActivityStreams JSON or an
  /// address, and tells [audience]. Returns the activity's address.
  ///
  /// What is created, updated or deleted has an address of this server's own
  /// ([FederationAddresses.object]), which `LocalActors.object` answers.
  /// It is said to be by [sender] and for [audience] unless it says
  /// otherwise. Deleting something, or undoing an activity, also takes it
  /// out of the outbox and stops what of it wasn't delivered yet.
  ///
  /// [terms] are further JSON-LD contexts, for properties of the host's own.
  /// Activities with the same [orderingKey], the object's address unless
  /// given, reach each server in order.
  ///
  /// It is written in [context] and delivered later, so it goes out if and
  /// only if the host's own transaction holds. An actor's first activity
  /// makes its keys, which takes a second or more: [prepareActor] does so
  /// beforehand.
  Future<Uri> publish(
    C context, {
    required String sender,
    required String type,
    required Object object,
    required Audience audience,
    List<Object?> terms = const [],
    String? orderingKey,
  }) {
    _checkIdentifier(sender);
    return _outbox.publish(
      context,
      sender: sender,
      type: type,
      object: object,
      audience: audience,
      terms: terms,
      orderingKey: orderingKey,
    );
  }

  /// The public activity of a local actor at [uri], which [publish] returned,
  /// as it is sent; null for none.
  Future<Map<String, Object?>?> activityAt(C context, Uri uri) async =>
      switch (uri.pathSegments) {
        ['ap', 'activities', final id]
            when isSameOrigin(uri, addresses.origin) =>
          (await _store.publicActivity(context, id))?.json,
        _ => null,
      };

  /// Makes the keys of [identifier] unless it has some.
  Future<void> prepareActor(C context, String identifier) async {
    _checkIdentifier(identifier);
    await _identities.of(context, identifier);
  }

  /// Gives the local actor [identifier], or this server's own
  /// ([instanceIdentifier]), new keys in place of those it has: where
  /// somebody else may have got hold of them, or where they can't be read
  /// any more. Its followers stay and are told. Throws a [StateError] where
  /// it has no keys yet, or is deleted.
  ///
  /// Other servers read the new keys once something signed with them comes
  /// that the old ones don't fit. Until a server does, it still believes the
  /// old ones. Making keys takes a second or more.
  Future<void> replaceKeys(C context, String identifier) async {
    if (identifier != instanceIdentifier) {
      _checkIdentifier(identifier);
    }
    await _store.atomically(context, (context) async {
      await _identities.replace(context, identifier);
      if (identifier != instanceIdentifier &&
          await _actors.byIdentifier(context, identifier) != null) {
        await updateActor(context, identifier);
      }
    });
  }

  /// Everyone here who has keys, this server's own actor
  /// ([instanceIdentifier]) among them, but for those deleted: whom
  /// [replaceKeys] is for once the store's keys are lost or known to others.
  Future<Set<String>> actorsWithKeys(C context) => _store.identifiers(context);

  /// Tells everyone who knows the local actor [identifier] that it changed.
  Future<void> updateActor(C context, String identifier) async {
    final actor = await _actors.byIdentifier(context, identifier);
    if (actor == null) {
      throw ArgumentError.value(identifier, 'identifier', 'No such actor');
    }
    await publish(
      context,
      sender: identifier,
      type: 'Update',
      object: await _actorDocument(context, actor),
      audience: const Audience.public(),
    );
  }

  /// Deletes the local actor [identifier] for good: whoever follows it or is
  /// followed by it is told, its follows and activities go, and its address
  /// answers that it is gone. The identifier can't be used again. [actors]
  /// of other servers and the followers of the local actors [followersOf] are
  /// told too: whoever has posts of its without following it.
  Future<void> deleteActor(
    C context,
    String identifier, {
    Set<Uri> actors = const {},
    Set<String> followersOf = const {},
  }) async {
    _checkIdentifier(identifier);
    if (await _store.identity(context, identifier)
        case null || (isDeleted: true, keys: _)) {
      return;
    }
    await _store.atomically(context, (context) async {
      final id = Outbox.newId();
      final actor = '${addresses.actor(identifier)}';
      await _outbox.send(
        context,
        sender: identifier,
        id: id,
        json: {
          'type': 'Delete',
          'actor': actor,
          'to': ['$publicAudience'],
          'object': actor,
        },
        targets: {
          for (final each in {identifier, ...followersOf})
            for (final inbox in await _store.followerInboxes(context, each))
              ToInbox(inbox),
          for (final actor in {
            ...await _store.followedBy(context, identifier),
            ...actors,
          })
            ToActor(actor),
        },
      );
      await _store.deleteIdentity(context, identifier, last: id);
    });
  }

  /// Tells everyone following the local actor [identifier] that it moved to
  /// [to], whom their servers then have them follow instead. Its
  /// [LocalActor.movedTo] must say so already, and the actor at [to] must
  /// name this one in its `alsoKnownAs` ("account aliases" on Mastodon);
  /// throws a [StateError] where it doesn't, a [FetchException] where it
  /// can't be read. Asks the other server, so better called outside a
  /// transaction.
  ///
  /// The followers stay until their servers take them along. Posts stay here
  /// too: no server moves those.
  Future<void> moveActor(C context, String identifier, Uri to) async {
    _checkIdentifier(identifier);
    await _follows.move(context, identifier, to);
  }

  // Following.

  /// Has the local actor [identifier] ask to follow the actor at [remote],
  /// which it does once the other accepts. Throws a [FetchException] where
  /// there is no such actor. Asks the other server, so better called outside
  /// a transaction.
  Future<void> follow(C context, String identifier, Uri remote) {
    _checkIdentifier(identifier);
    return _follows.follow(context, identifier, remote);
  }

  /// Has [identifier] follow [remote] no longer, or not ask to any more.
  Future<void> unfollow(C context, String identifier, Uri remote) =>
      _follows.unfollow(context, identifier, remote);

  /// Whether [identifier] follows [remote], and whether it was accepted;
  /// null where it doesn't.
  Future<Follow?> following(C context, String identifier, Uri remote) =>
      _store.following(context, identifier, remote);

  /// The local actors following [remote]: whom what it sends is for.
  Future<Set<String>> localFollowersOf(C context, Uri remote) =>
      _store.localFollowersOf(context, remote);

  /// The followers of [identifier], or with [isAccepted] false those who
  /// wait for an answer, by address, at most [limit] after [after].
  Future<List<Follow>> followers(
    C context,
    String identifier, {
    bool isAccepted = true,
    int limit = 50,
    Uri? after,
  }) => _store.followers(
    context,
    identifier,
    isAccepted: isAccepted,
    limit: limit,
    after: after,
  );

  /// Who follows any of [identifiers], such as all that are one person's,
  /// each once, by address, at most [limit] after [after].
  Future<List<FollowerOfSome>> followersOfSome(
    C context,
    Set<String> identifiers, {
    int limit = 50,
    Uri? after,
  }) => _store.followersOfSome(
    context,
    identifiers,
    limit: limit,
    after: after,
  );

  /// Lets [remote], who asked to, follow [identifier].
  Future<void> acceptFollower(C context, String identifier, Uri remote) =>
      _follows.answer(context, identifier, remote, isAccepted: true);

  /// Has [remote] not follow [identifier], whether it asked to or did.
  Future<void> removeFollower(C context, String identifier, Uri remote) =>
      _follows.answer(context, identifier, remote, isAccepted: false);

  // Other servers.

  /// The object at [uri], read from its own server now. Throws a
  /// [FetchException].
  Future<ApObject> fetch(C context, Uri uri) async =>
      ApObject(await _remoteActors.document(context, uri));

  /// The actor at [id], as read within the last day, or now. Throws a
  /// [FetchException].
  Future<RemoteActor> remoteActor(C context, Uri id) =>
      _remoteActors.actor(context, id);

  /// The actor at [id] as this server last read it, asking nobody; null
  /// where it doesn't know it (any more).
  Future<RemoteActor?> knownActor(C context, Uri id) async =>
      (await _store.remoteActor(context, id))?.actor;

  /// What [received] reports of this server; null where it is no `Flag`, and
  /// where it names nothing here. Whether what it names is there, and still
  /// public, is the host's to see.
  Report? reportOf(ReceivedActivity received) {
    if (received.type != 'Flag') {
      return null;
    }
    final activity = received.activity;
    final reported = activity.uris('object');
    final actors = {
      for (final uri in reported) ?addresses.identifierAt(uri),
    };
    final objects = {
      for (final uri in reported) ?addresses.objectAt(uri),
    };
    if (actors.isEmpty && objects.isEmpty) {
      return null;
    }
    return (
      actors: actors,
      objects: objects,
      // Mastodon and Misskey write it in one, Lemmy in the other.
      text: (activity.text('content') ?? activity.text('summary') ?? '').trim(),
    );
  }

  /// The actor of another server a person names, `@ada@example.org`; null
  /// for what is no such name. Throws a [FetchException].
  Future<RemoteActor?> findActor(C context, String name) async {
    final handle = parseHandle(name);
    if (handle == null) {
      return null;
    }
    final id = await _client.actorOf(
      handle,
      mayAsk: (uri) => _remoteActors.mayAsk(context, uri),
    );
    return await remoteActor(context, id);
  }

  /// Blocks [domain] and every name below it: nothing is taken from it, sent
  /// to it or asked of it, and its actors are forgotten with their follows.
  Future<void> blockDomain(C context, String domain) =>
      _store.blockDomain(context, _domain(domain));

  Future<void> unblockDomain(C context, String domain) =>
      _store.unblockDomain(context, _domain(domain));

  Future<List<String>> blockedDomains(C context) =>
      _store.blockedDomains(context);

  static String _domain(String text) {
    final domain = text.trim().toLowerCase();
    if (!RegExp(r'^[a-z0-9-]+(\.[a-z0-9-]+)+$').hasMatch(domain)) {
      throw ArgumentError.value(text, 'domain', 'Not a domain');
    }
    return domain;
  }

  // What the host calls from time to time.

  /// Delivers what is due, at most [limit] at once, and returns how many it
  /// tried. [run] gives each a context of its own, outside a transaction.
  /// Several of the host's processes may call it at the same time.
  Future<int> deliverDue(
    Future<void> Function(Future<void> Function(C context) action) run, {
    int limit = 20,
  }) => _outbox.deliverDue(run, limit: limit);

  /// Forgets what is of no more use.
  Future<void> prune(C context) => _store.prune(
    context,
    receivedBefore: clock.now().subtract(receivedLifetime),
    actorsBefore: clock.now().subtract(const Duration(days: 30)),
  );

  // What other servers ask.

  /// The answer to [request]; null for an address that isn't federation's.
  /// It must have come over the server's public address: of its own
  /// [HttpMessage.uri], the path and query count, the rest being
  /// [FederationAddresses.origin]'s, whatever a proxy made of it.
  Future<HttpAnswer?> handle(C context, HttpMessage request) async {
    final own = HttpMessage(
      method: request.method,
      uri: Uri.parse(
        '${addresses.origin.scheme}://${authorityOf(addresses.origin)}'
        '${request.target}',
      ),
      headers: request.headers,
      body: request.body,
    );
    final isGet = own.method == 'GET' || own.method == 'HEAD';
    if (requiresSignedReads && isGet) {
      final refusal = await _readRefusal(context, own);
      if (refusal != null) {
        return refusal;
      }
    }
    switch (own.uri.pathSegments) {
      case ['ap', 'inbox'] || ['ap', 'actor', 'inbox']:
        return await _receive(context, own, null);
      case ['ap', 'actors', final identifier, 'inbox']
          when isIdentifier(identifier):
        return await _receive(context, own, identifier);
      case ['.well-known', 'webfinger' || 'nodeinfo'] ||
              ['nodeinfo', _] ||
              ['ap', _, ...]
          when !isGet:
        return HttpAnswer(405, headers: const {'allow': 'GET, HEAD'});
      case ['.well-known', 'webfinger']:
        return await _webFinger(context, own.uri);
      case ['.well-known', 'nodeinfo']:
        return _public(
          nodeInfoLinks(addresses.origin),
          contentType: 'application/json',
        );
      case ['nodeinfo', final version]:
        return nodeInfoVersions.contains(version)
            ? _public(
                nodeInfoDocument(
                  version,
                  software: software,
                  isOpenToSignUps: isOpenToSignUps,
                  usage: await _actors.usage(context),
                ),
                contentType: nodeInfoType(version),
              )
            : HttpAnswer(404);
      case ['ap', 'actor']:
        return _document(await _instanceActor(context));
      case ['ap', 'actors', final identifier, ...final rest]
          when isIdentifier(identifier):
        return await _actor(context, own, identifier, rest);
      case ['ap', 'activities', final id]:
        final activity = await _store.publicActivity(context, id);
        // Whoever isn't here for others, for now or for good, says nothing.
        return activity == null ||
                (activity.sender != instanceIdentifier &&
                    await _actors.byIdentifier(context, activity.sender) ==
                        null)
            ? HttpAnswer(404)
            : _document(activity.json);
      case ['ap', 'objects', ...final id] when id.isNotEmpty:
        final object = await _actors.object(context, id.join('/'));
        return object == null
            ? HttpAnswer(404)
            : _document({
                if (!object.containsKey('@context'))
                  '@context': activityStreamsContext,
                ...object,
              }, status: object['type'] == 'Tombstone' ? 410 : 200);
      case ['ap', ...]:
        return HttpAnswer(404);
      default:
        return null;
    }
  }

  /// What to answer [request], a GET, with instead of what it asks for,
  /// where that is given only to who signs for it; null where it may have
  /// it.
  Future<HttpAnswer?> _readRefusal(C context, HttpMessage request) async {
    switch (request.uri.pathSegments) {
      // The server's own actor is there for all: another server that wants
      // signatures too must read its key before it can answer.
      case ['ap', final part, ...] when part != 'actor':
        break;
      default:
        return null;
    }
    if (request.uri.pathSegments case ['ap', 'actors', final identifier]
        when isIdentifier(identifier)) {
      final actor = await _localActor(context, identifier);
      if (_pageFor(request, actor) case final page?) {
        return page;
      }
    }
    try {
      return await _senders.ofRead(context, request) == null
          ? HttpAnswer(403)
          : null;
    } on Unproven {
      return HttpAnswer(401, headers: const {'cache-control': 'no-store'});
    } on TooMuch catch (error) {
      return error.answer;
    }
  }

  /// Leads a person's browser to the page of [actor]: JSON is for servers.
  static HttpAnswer? _pageFor(HttpMessage request, LocalActor? actor) =>
      switch (actor?.url) {
        final url? when _wantsPage(request) => HttpAnswer(
          303,
          headers: {'location': '$url', 'vary': 'Accept'},
        ),
        _ => null,
      };

  Future<HttpAnswer> _receive(
    C context,
    HttpMessage request,
    String? recipient,
  ) async {
    if (request.method != 'POST') {
      return HttpAnswer(405, headers: const {'allow': 'POST'});
    }
    if (request.body.length > maxInboxBytes) {
      return HttpAnswer(413);
    }
    if (!isActivityType(request.headers['content-type'])) {
      return HttpAnswer(415);
    }
    if (recipient != null &&
        await _actors.byIdentifier(context, recipient) == null) {
      return HttpAnswer(404);
    }
    return await _inbox.receive(context, request, recipient: recipient);
  }

  Future<HttpAnswer> _webFinger(C context, Uri uri) async {
    final Map<String, List<String>> query;
    try {
      query = uri.queryParametersAll;
    } on FormatException {
      return HttpAnswer(400);
    }
    final resource = switch (query['resource']) {
      [final resource] when resource.isNotEmpty => resource,
      _ => null,
    };
    if (resource == null) {
      return HttpAnswer(400);
    }
    final found = await _found(context, resource);
    if (found == null) {
      return HttpAnswer(
        404,
        headers: const {'access-control-allow-origin': '*'},
      );
    }
    final document = webFingerDocument(
      (username: found.username, domain: accountDomain),
      actor: found.id,
      page: found.page,
    );
    final wanted = query['rel'];
    return _public({
      ...document,
      if (wanted != null)
        'links': [
          for (final link in document['links']! as List<Map<String, String>>)
            if (wanted.contains(link['rel'])) link,
        ],
    }, contentType: jrdJson);
  }

  /// The local actor WebFinger's [resource] is, a name or an address.
  Future<({String username, Uri id, Uri? page})?> _found(
    C context,
    String resource,
  ) async {
    final instance = (
      username: accountDomain,
      id: addresses.actor(instanceIdentifier),
      page: null,
    );
    String? identifier;
    if (resource.startsWith('http')) {
      final uri = uriOf(resource);
      if (uri == instance.id) {
        return instance;
      }
      identifier = uri == null ? null : addresses.identifierAt(uri);
    } else if (parseHandle(resource) case (:final username, :final domain)
        when domain == accountDomain ||
            domain == authorityOf(addresses.origin)) {
      if (username.toLowerCase() == accountDomain) {
        return instance;
      }
      identifier = await _actors.identifierOf(context, username);
    }
    final actor = identifier == null
        ? null
        : await _localActor(context, identifier);
    return actor == null
        ? null
        : (
            username: actor.username,
            id: addresses.actor(actor.identifier),
            page: actor.url,
          );
  }

  /// The local actor [identifier]; null where there is none, or no more.
  Future<LocalActor?> _localActor(C context, String identifier) async =>
      await _identities.isDeleted(context, identifier)
      ? null
      : await _actors.byIdentifier(context, identifier);

  Future<HttpAnswer> _actor(
    C context,
    HttpMessage request,
    String identifier,
    List<String> rest,
  ) async {
    if (await _identities.isDeleted(context, identifier)) {
      return _document({
        '@context': activityStreamsContext,
        'id': '${addresses.actor(identifier)}',
        'type': 'Tombstone',
      }, status: 410);
    }
    final actor = await _actors.byIdentifier(context, identifier);
    if (actor == null) {
      return HttpAnswer(404);
    }
    switch (rest) {
      case []:
        return _pageFor(request, actor) ??
            _document(await _actorDocument(context, actor));
      case ['followers']:
        // How many alone: who follows whom is nobody else's to list.
        return _document(
          _collection(
            addresses.followers(identifier),
            actor.tellsCounts
                ? await _store.followerCount(context, identifier)
                : null,
          ),
        );
      case ['following']:
        return _document(
          _collection(
            addresses.following(identifier),
            actor.tellsCounts
                ? await _store.followingCount(context, identifier)
                : null,
          ),
        );
      case ['outbox']:
        return await _outboxOf(context, request.uri, identifier);
      default:
        return HttpAnswer(404);
    }
  }

  static bool _wantsPage(HttpMessage request) {
    final accept = request.headers['accept'] ?? '';
    return accept.contains('text/html') && !accept.contains('json');
  }

  Future<HttpAnswer> _outboxOf(
    C context,
    Uri uri,
    String identifier,
  ) async {
    final outbox = addresses.outbox(identifier);
    final query = uri.queryParameters;
    if (query['page'] != 'true') {
      return _document({
        ..._collection(outbox, await _store.outboxCount(context, identifier)),
        'first': '${outbox.replace(queryParameters: {'page': 'true'})}',
      });
    }
    final activities = await _store.outbox(
      context,
      identifier,
      limit: _outboxPage,
      before: query['before'],
    );
    return _document({
      '@context': activityStreamsContext,
      'id': '${outbox.replace(queryParameters: query)}',
      'type': 'OrderedCollectionPage',
      'partOf': '$outbox',
      if (activities.length == _outboxPage)
        'next':
            '${outbox.replace(queryParameters: {'page': 'true', 'before': activities.last.id})}',
      'orderedItems': [for (final activity in activities) activity.json],
    });
  }

  static Map<String, Object?> _collection(Uri id, int? count) => {
    '@context': activityStreamsContext,
    'id': '$id',
    'type': 'OrderedCollection',
    'totalItems': ?count,
  };

  Future<Map<String, Object?>> _instanceActor(C context) => _actorDocument(
    context,
    LocalActor(
      identifier: instanceIdentifier,
      username: accountDomain,
      type: ActorType.application,
      approvesFollowers: true,
    ),
  );

  Future<Map<String, Object?>> _actorDocument(
    C context,
    LocalActor actor,
  ) async {
    final identifier = actor.identifier;
    final id = '${addresses.actor(identifier)}';
    final identity = await _identities.of(context, identifier);
    return {
      ...actor.more,
      '@context': [
        activityStreamsContext,
        'https://w3id.org/security/v1',
        'https://w3id.org/security/multikey/v1',
        {
          'toot': 'http://joinmastodon.org/ns#',
          'discoverable': 'toot:discoverable',
          'manuallyApprovesFollowers': 'as:manuallyApprovesFollowers',
          'alsoKnownAs': {'@id': 'as:alsoKnownAs', '@type': '@id'},
          'movedTo': {'@id': 'as:movedTo', '@type': '@id'},
        },
        ...switch (actor.more['@context']) {
          null => const [],
          final List<Object?> terms => terms,
          final Object terms => [terms],
        },
      ],
      'id': id,
      'type': actor.type.name,
      'preferredUsername': actor.username,
      'name': ?actor.name,
      'summary': ?actor.summaryHtml,
      'url': ?actor.url?.toString(),
      if (actor.avatar case (:final url, :final mediaType))
        'icon': {'type': 'Image', 'mediaType': mediaType, 'url': '$url'},
      if (actor.alsoKnownAs.isNotEmpty)
        'alsoKnownAs': [for (final uri in actor.alsoKnownAs) '$uri'],
      'movedTo': ?actor.movedTo?.toString(),
      'published': ?actor.createdAt?.toUtc().toIso8601String(),
      'inbox': '${addresses.inbox(identifier)}',
      'outbox': '${addresses.outbox(identifier)}',
      'followers': '${addresses.followers(identifier)}',
      'following': '${addresses.following(identifier)}',
      'endpoints': {'sharedInbox': '${addresses.sharedInbox}'},
      'manuallyApprovesFollowers': actor.approvesFollowers,
      'discoverable': actor.isDiscoverable,
      'publicKey': {
        'id': '${addresses.rsaKey(identifier)}',
        'owner': id,
        'publicKeyPem': identity.rsa.publicKey.toPem(),
      },
      'assertionMethod': [
        {
          'id': '${addresses.ed25519Key(identifier)}',
          'type': 'Multikey',
          'controller': id,
          'publicKeyMultibase': identity.ed25519.multikey,
        },
      ],
    };
  }

  HttpAnswer _document(Map<String, Object?> json, {int status = 200}) =>
      HttpAnswer.json(
        json,
        status: status,
        contentType: activityJson,
        headers: {
          'vary': 'Accept',
          'x-content-type-options': 'nosniff',
          // Given to one, so that no cache gives it to the next.
          if (requiresSignedReads) 'cache-control': 'private, no-store',
        },
      );

  static HttpAnswer _public(
    Map<String, Object?> json, {
    required String contentType,
  }) => HttpAnswer.json(
    json,
    contentType: contentType,
    headers: const {'access-control-allow-origin': '*'},
  );

  static void _checkIdentifier(String identifier) {
    if (!isIdentifier(identifier)) {
      throw ArgumentError.value(
        identifier,
        'identifier',
        'Not 1 to 64 letters, digits, - and _',
      );
    }
  }
}
