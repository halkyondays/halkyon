import 'package:halkyone_federation/halkyone_federation.dart';
import 'package:halkyone_federation_server/src/database_store.dart';
import 'package:halkyone_federation_server/src/federation_context.dart';
import 'package:halkyone_federation_server/src/key_sealing.dart';
import 'package:halkyone_federation_server/src/visitor_limit.dart';
import 'package:serverpod/serverpod.dart';

/// How a host sets federation up: once, on its pod, before the pod starts
/// ([configure]); then `addFederationRoutes`, and a `FederationWorker` once
/// the pod has started.
abstract final class HalkyoneFederation {
  /// Sets [pod] up to federate as [origin], `https://example.org`, where its
  /// web server is reached, and returns what does it, as [of] does later.
  /// Every actor's address starts with [origin], so it can never change;
  /// what others know the actors by, `@ada@example.org`, may have another
  /// domain, [accountDomain], which then answers `/.well-known/webfinger`
  /// with this server's.
  ///
  /// [actors] says who is here, and [listeners] hear what comes in, by the
  /// activity's type. [senderLimit] is how much one server may send, counted
  /// in this process; null for any amount. [visitorLimit] is how much one visitor
  /// may ask, and send without proving who they are; null, as by default, for
  /// any amount, as only the host knows how to tell its visitors apart. With [requiresSignedReads], actors
  /// and posts are given only to servers that sign for them and aren't
  /// blocked. [transport] is for tests; by default a
  /// [SafeTransport], which reaches public addresses alone.
  ///
  /// The actors' private keys are kept sealed under the password
  /// `federationKey` (`SERVERPOD_PASSWORD_federationKey`), 32 characters or
  /// more; throws a [StateError] without one. Without the same one later,
  /// the actors can't sign until each was given new keys
  /// (`FederationServer.replaceKeys`).
  static FederationServer<FederationContext> configure(
    Serverpod pod, {
    required Uri origin,
    required LocalActors<FederationContext> actors,
    required Software software,
    String? accountDomain,
    bool isOpenToSignUps = false,
    Map<String, ActivityListener<FederationContext>> listeners = const {},
    SenderLimit? senderLimit = const SenderLimit(),
    VisitorLimit? visitorLimit,
    bool requiresSignedReads = false,
    FederationTransport? transport,
  }) {
    _visitorLimits[pod] = visitorLimit;
    return _ofPod[pod] = FederationServer(
      origin: origin,
      accountDomain: accountDomain,
      store: DatabaseFederationStore(
        KeySealing(pod.getPassword('federationKey')),
      ),
      actors: actors,
      transport:
          transport ??
          SafeTransport(
            userAgent: '${software.name}/${software.version} (+$origin)',
          ),
      software: software,
      isOpenToSignUps: isOpenToSignUps,
      listeners: listeners,
      senderLimit: senderLimit,
      requiresSignedReads: requiresSignedReads,
      log: (context, message) => context.session.log(message),
    );
  }

  /// What federates for [pod]; throws where [configure] wasn't called.
  static FederationServer<FederationContext> of(Serverpod pod) =>
      _ofPod[pod] ??
      (throw StateError(
        'Federation is not set up: call HalkyoneFederation.configure(pod, …) '
        'before the pod starts.',
      ));

  /// How much one visitor of [pod] may ask; null for any amount.
  static VisitorLimit? visitorLimitOf(Serverpod pod) => _visitorLimits[pod];

  static final _visitorLimits = Expando<VisitorLimit>('Visitor limit');

  static final _ofPod = Expando<FederationServer<FederationContext>>(
    'halkyone_federation',
  );
}
