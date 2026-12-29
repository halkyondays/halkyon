import 'package:serverpod/serverpod.dart';

/// What federation's code runs in: a session, and the transaction what it
/// writes belongs to, null outside of one. A host's listeners and
/// `LocalActors` pass both on to their own queries.
typedef FederationContext = ({Session session, Transaction? transaction});

extension FederationContextOfSession on Session {
  /// This session, for a `FederationServer`'s methods; with [transaction],
  /// what they write holds if and only if it does.
  FederationContext federation([Transaction? transaction]) =>
      (session: this, transaction: transaction);
}
