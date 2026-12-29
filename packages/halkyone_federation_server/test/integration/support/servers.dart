import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:halkyone_federation/testing.dart';
import 'package:halkyone_federation_server/federation.dart';
import 'package:halkyone_federation_server/halkyone_federation_server.dart';
import 'package:serverpod/serverpod.dart';

/// Reaches each server by its name on this machine, over HTTP: what stands
/// in for the internet's names and certificates.
final class LocalNetwork implements FederationTransport {
  /// Each server's port, by its host.
  final Map<String, int> ports = {};

  /// Every answer, in order.
  final List<HttpAnswer> answers = [];

  final _client = HttpClient()..autoUncompress = false;

  @override
  Future<HttpAnswer> send(HttpMessage request) async {
    final port = ports[request.authority];
    if (port == null) {
      throw TransportException('${request.authority} is unreachable.');
    }
    final sent = await _client.openUrl(
      request.method,
      Uri.parse('http://localhost:$port${request.target}'),
    );
    sent.followRedirects = false;
    request.headers.forEach(sent.headers.set);
    sent.headers.set('host', request.authority);
    if (request.body.isNotEmpty) {
      sent
        ..contentLength = request.body.length
        ..add(request.body);
    }
    final answer = await sent.close();
    final headers = <String, String>{};
    answer.headers.forEach(
      (name, values) => headers[name] = values.join(', '),
    );
    final received = HttpAnswer(
      answer.statusCode,
      headers: headers,
      body: await _bytesOf(answer),
    );
    answers.add(received);
    return received;
  }

  void close() => _client.close(force: true);
}

Future<Uint8List> _bytesOf(Stream<List<int>> stream) async {
  final bytes = BytesBuilder(copy: false);
  await stream.forEach(bytes.add);
  return bytes.takeBytes();
}

/// A server's people, each by the identifier `id-<username>`.
final class People<C> extends LocalActors<C> {
  People(this.usernames);

  final Set<String> usernames;

  /// What each is also known as, and where they moved to, by username.
  final Map<String, Set<Uri>> aliases = {};
  final Map<String, Uri> moved = {};

  @override
  Future<LocalActor?> byIdentifier(C context, String identifier) async =>
      usernames.any((username) => 'id-$username' == identifier)
      ? LocalActor(
          identifier: identifier,
          username: identifier.substring('id-'.length),
          alsoKnownAs: aliases[identifier.substring('id-'.length)] ?? const {},
          movedTo: moved[identifier.substring('id-'.length)],
        )
      : null;

  @override
  Future<String?> identifierOf(C context, String username) async =>
      usernames.contains(username.toLowerCase())
      ? 'id-${username.toLowerCase()}'
      : null;
}

/// Another server, on halkyone_federation alone: its store in memory, its
/// web server Dart's own.
final class OtherServer {
  OtherServer._(
    this._http,
    this.server,
    this.store,
    this.people,
    this.heard,
  );

  static Future<OtherServer> start(
    LocalNetwork network,
    String host, {
    bool requiresSignedReads = false,
  }) async {
    final http = await HttpServer.bind('localhost', 0);
    network.ports[host] = http.port;
    final store = MemoryFederationStore<String>();
    final heard = <ReceivedActivity>[];
    final people = People<String>({'bob'});
    final server = FederationServer<String>(
      origin: Uri.parse('https://$host'),
      store: store,
      actors: people,
      requiresSignedReads: requiresSignedReads,
      transport: network,
      software: Software(name: 'other', version: '1.0'),
      listeners: {
        for (final type in ['Create', 'Delete'])
          type: (_, activity) async => heard.add(activity),
      },
    );
    final other = OtherServer._(http, server, store, people, heard);
    http.listen((request) => unawaited(other._answer(request)));
    return other;
  }

  final HttpServer _http;
  final FederationServer<String> server;
  final MemoryFederationStore<String> store;
  final People<String> people;
  final List<ReceivedActivity> heard;

  Uri get bob => server.addresses.actor('id-bob');

  Future<void> _answer(HttpRequest request) async {
    final headers = <String, String>{};
    request.headers.forEach(
      (name, values) => headers[name] = values.join(', '),
    );
    final answer = await server.handle(
      '',
      HttpMessage(
        method: request.method,
        uri: request.requestedUri,
        headers: headers,
        body: await _bytesOf(request),
      ),
    );
    request.response.statusCode = answer?.status ?? 404;
    answer?.headers.forEach(request.response.headers.set);
    request.response.add(answer?.body ?? const []);
    await request.response.close();
  }

  /// Delivers what is due.
  Future<int> deliver() => server.deliverDue((action) => action(''));

  Future<void> stop() => _http.close(force: true);
}

/// Empties the module's tables.
Future<void> forgetEverything(Session session) => session.db.unsafeExecute(
  'TRUNCATE ${<Table<Object?>>[
    ActivityPubActivity.t,
    ActivityPubDelivery.t,
    ActivityPubFollower.t,
    ActivityPubFollowing.t,
    ActivityPubReceived.t,
    ActivityPubRemoteActor.t,
    FederationBlockedDomain.t,
    FederationIdentity.t,
  ].map((table) => '"${table.tableName}"').join(', ')}',
);
