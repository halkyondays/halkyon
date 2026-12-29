import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:halkyone_federation/halkyone_federation.dart';
import 'package:halkyone_federation/testing.dart';

/// The moment tests begin at.
final start = DateTime.utc(2026, 12, 29, 12);

/// A server's people, by identifier, and what they published.
final class People() extends LocalActors<String> {
  final Map<String, LocalActor> actors = {};

  final Map<String, Map<String, Object?>> objects = {};

  /// Whom nobody here lets follow them.
  final Set<Uri> unwanted = {};

  @override
  Future<LocalActor?> byIdentifier(String context, String identifier) async =>
      actors[identifier];

  @override
  Future<String?> identifierOf(String context, String username) async => actors
      .values
      .where((actor) => actor.username == username.toLowerCase())
      .firstOrNull
      ?.identifier;

  @override
  Future<FollowerDecision> decideOnFollower(
    String context,
    LocalActor actor,
    RemoteActor follower,
  ) async => unwanted.contains(follower.id)
      ? FollowerDecision.reject
      : await super.decideOnFollower(context, actor, follower);

  /// Whom nobody here moves along to.
  final Set<Uri> unwantedMoves = {};

  /// Told where somebody followed here moved to.
  void Function(Uri to)? onMove;

  @override
  Future<Set<String>> followersMoving(
    String context,
    Set<String> followers, {
    required Uri from,
    required Uri to,
  }) async {
    onMove?.call(to);
    return unwantedMoves.contains(to) ? {} : followers;
  }

  @override
  Future<Map<String, Object?>?> object(String context, String id) async =>
      objects[id];

  @override
  Future<({int? halfYear, int? month, int? total})> usage(
    String context,
  ) async => (total: actors.length, month: 1, halfYear: null);
}

/// A server on [network] at [host], with what it heard.
final class TestServer(
  final TestNetwork network,
  final String host, {
  String? accountDomain,
  SenderLimit? senderLimit = const SenderLimit(),
  bool requiresSignedReads = false,
}) {
  this {
    server = FederationServer(
      origin: Uri.parse('https://$host'),
      accountDomain: accountDomain,
      senderLimit: senderLimit,
      requiresSignedReads: requiresSignedReads,
      store: store,
      actors: people,
      transport: network,
      software: Software(name: 'test', version: '1.0'),
      log: (_, message) => log.add(message),
      listeners: {
        for (final type in const [
          'Announce',
          'Create',
          'Delete',
          'Flag',
          'Like',
          'Move',
          'Undo',
          'Update',
        ])
          type: (_, activity) async {
            if (failing) {
              throw StateError('The listener fails.');
            }
            heard.add(activity);
          },
      },
    );
    network.add(server, () => 'request');
  }

  final store = MemoryFederationStore<String>();
  final people = People();
  final heard = <ReceivedActivity>[];
  final log = <String>[];
  bool failing = false;
  late final FederationServer<String> server;

  Uri actor(String identifier) => server.addresses.actor(identifier);

  /// Adds a person named [username] signing with [keys]; their identifier.
  Future<String> person(
    String username,
    ActorKeys keys, {
    bool approvesFollowers = false,
    Set<Uri> alsoKnownAs = const {},
    Uri? movedTo,
  }) async {
    final identifier = 'id-$username';
    people.actors[identifier] = LocalActor(
      identifier: identifier,
      username: username,
      name: username.toUpperCase(),
      url: Uri.parse('https://$host/@$username'),
      approvesFollowers: approvesFollowers,
      alsoKnownAs: alsoKnownAs,
      movedTo: movedTo,
    );
    await store.addIdentity('setup', identifier, keys);
    return identifier;
  }

  /// Delivers what is due.
  Future<int> deliver() => server.deliverDue((action) => action('delivery'));

  Future<HttpAnswer> get(
    String path, {
    Map<String, String> headers = const {'accept': activityJson},
  }) async => (await server.handle(
    'request',
    HttpMessage(
      method: 'GET',
      uri: Uri.parse('https://$host$path'),
      headers: headers,
    ),
  ))!;
}

/// Delivers on every one of [servers] until nothing is due.
Future<void> settle(List<TestServer> servers) async {
  var delivered = 1;
  while (delivered > 0) {
    delivered = 0;
    for (final server in servers) {
      delivered += await server.deliver();
    }
  }
}

Map<String, Object?> jsonOf(HttpAnswer answer) => decodeJsonObject(answer.body);

/// A POST of [activity] to [inbox], signed with [key] as [keyId].
HttpMessage signedPost(
  Uri inbox,
  Map<String, Object?> activity, {
  required Uri keyId,
  required RsaKeyPair key,
  HttpSignatureStyle style = HttpSignatureStyle.cavage,
  DateTime? at,
}) => signRequest(
  HttpMessage(
    method: 'POST',
    uri: inbox,
    headers: const {'content-type': activityJson},
    body: utf8.encode(jsonEncode(activity)),
  ),
  style: style,
  keyId: keyId,
  key: key,
  now: at ?? clock.now(),
);

/// Keys for an actor; RSA's take a second or so to make.
Future<ActorKeys> newKeys() async => (
  rsaPem: (await RsaKeyPair.generate()).toPem(),
  ed25519Seed: (await Ed25519KeyPair.generate()).seed,
);
