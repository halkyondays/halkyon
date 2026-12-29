import 'dart:typed_data';

import 'package:halkyone_federation/halkyone_federation.dart';
import 'package:halkyone_federation_server/src/federation.dart';
import 'package:halkyone_federation_server/src/federation_context.dart';
import 'package:serverpod/serverpod.dart';

/// Answers other servers on [pod]'s web server, at
/// `/.well-known/webfinger`, `/.well-known/nodeinfo`, `/nodeinfo/…` and
/// `/ap/…`, which a proxy in front must hand through with their `Host` and
/// signature headers. Call it after `HalkyoneFederation.configure`, before the
/// pod starts; a pod without a web server gets no routes.
void addFederationRoutes(Serverpod pod) {
  if (pod.config.webServer == null) {
    return;
  }
  final server = HalkyoneFederation.of(pod);
  for (final path in [
    '/.well-known/webfinger',
    '/.well-known/nodeinfo',
    '/nodeinfo/*',
    '/ap/**',
  ]) {
    pod.webServer.addRoute(FederationRoute(server), path);
  }
}

/// Hands a request to [_server] and its answer back.
class FederationRoute extends Route {
  FederationRoute(this._server)
    : super(methods: {Method.get, Method.head, Method.post});

  final FederationServer<FederationContext> _server;

  @override
  Future<Result> handleCall(Session session, Request request) async {
    final (:body, :isWhole) = await _read(request);
    if (body == null) {
      return Response(
        413,
        headers: isWhole
            ? null
            : Headers.fromMap({
                'connection': ['close'],
              }),
      );
    }
    final answer = await _server.handle(
      session.federation(),
      HttpMessage(
        method: request.method.value,
        uri: request.url,
        headers: {
          for (final MapEntry(:key, :value) in request.headers.toMap().entries)
            key: value.join(', '),
        },
        body: body,
      ),
    );
    if (answer == null) {
      return Response.notFound();
    }
    final headers = {
      for (final MapEntry(:key, :value) in answer.headers.entries)
        if (key != 'content-type') key: [value],
    };
    return Response(
      answer.status,
      headers: Headers.fromMap(headers),
      body: answer.body.isEmpty
          ? null
          : Body(
              bytes: answer.body,
              bodyType: _typeOf(answer.headers['content-type']),
            ),
    );
  }

  /// The body of [request], null for one over [maxInboxBytes]. What is over is
  /// read all the same, and dropped: left on the connection, it keeps the next
  /// request there, which a proxy may send for somebody else, from being
  /// answered, and closing at once loses the sender the answer. A body beyond
  /// [_mostRead] isn't read to its end, and its connection must be closed.
  static Future<({Uint8List? body, bool isWhole})> _read(
    Request request,
  ) async {
    final bytes = BytesBuilder(copy: false);
    var length = 0;
    await for (final chunk in request.body.read()) {
      length += chunk.length;
      if (length > _mostRead) {
        return (body: null, isWhole: false);
      }
      if (length <= maxInboxBytes) {
        bytes.add(chunk);
      }
    }
    return (
      body: length > maxInboxBytes ? null : bytes.takeBytes(),
      isWhole: true,
    );
  }

  static const _mostRead = 16 * maxInboxBytes;

  static BodyType? _typeOf(String? contentType) => contentType == null
      ? null
      : BodyType.fromContentType(ContentTypeHeader.parse(contentType));
}
