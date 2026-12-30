/// Federation for a host's own code: setting it up
/// (`HalkyoneFederation.configure`), its web routes
/// (`addFederationRoutes`), the worker delivering what is sent
/// (`FederationWorker`), and halkyone_federation, whose `FederationServer`
/// does the rest.
library;

export 'package:halkyone_federation/halkyone_federation.dart';

export 'src/federation.dart';
export 'src/federation_context.dart';
export 'src/federation_routes.dart' show addFederationRoutes;
export 'src/federation_worker.dart';
export 'src/visitor_limit.dart';
