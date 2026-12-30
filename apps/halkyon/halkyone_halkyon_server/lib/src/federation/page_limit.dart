import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_federation_server/federation.dart';

/// How much one network may ask of what other servers and browsers read here
/// of published studysets and visible people, all of it together, and send
/// without proving who sends it: more than a big server asks, or a school
/// behind one address.
final pageLimit = VisitorLimit(
  const SenderLimit(burst: 600),
  visitorOf: networkOf,
);
