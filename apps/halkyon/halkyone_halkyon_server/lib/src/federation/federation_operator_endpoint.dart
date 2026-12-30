import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_federation_server/federation.dart';
import 'package:halkyone_halkyon_server/src/federation/federation_config.dart';
import 'package:halkyone_halkyon_server/src/federation/reports.dart';
import 'package:halkyone_halkyon_server/src/feed/feed_intake.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';

/// What the instance's operators do about other servers (ADR 0050): the
/// reports they sent, and the servers this one has nothing to do with. An
/// account reported is suspended as any other
/// (`InstanceOperatorEndpoint.suspend`), which hides it and its studysets
/// from other servers as well (`federates`). All but [overview] throw a [NotFoundException] (`federation`) where
/// the instance doesn't federate.
class FederationOperatorEndpoint extends Endpoint {
  @override
  Set<Scope> get requiredScopes => {identified, instanceOperator};

  FederationServer<FederationContext> _server(Session session) =>
      federatesOn(session.serverpod)
      ? HalkyoneFederation.of(session.serverpod)
      : throw NotFoundException(what: 'federation');

  /// How many reports wait and how many servers are blocked.
  Future<FederationOverview> overview(Session session) async {
    if (!federatesOn(session.serverpod)) {
      return FederationOverview(
        federates: false,
        reports: 0,
        blockedServers: 0,
      );
    }
    return FederationOverview(
      federates: true,
      // SELECT count(*) FROM "federation_report"
      reports: await FederationReport.db.count(session),
      blockedServers: (await _server(
        session,
      ).blockedDomains(session.federation())).length,
    );
  }

  /// The reports that wait, the longest waiting first, 50 from [offset] on.
  Future<List<FederationReportView>> reports(
    Session session, {
    required int offset,
  }) async {
    _server(session);
    return await waitingReports(session, offset: offset);
  }

  /// Takes the report [id] off the list, for good, whatever was done about
  /// it; one another operator settled already is as well.
  Future<void> settle(Session session, {required int id}) async {
    _server(session);
    // DELETE FROM "federation_report" WHERE "id" = $1
    await FederationReport.db.deleteWhere(
      session,
      where: (t) => t.id.equals(id),
    );
  }

  /// The servers blocked, in order.
  Future<List<String>> blockedServers(Session session) async =>
      await _server(session).blockedDomains(session.federation());

  /// Blocks [server], named by its domain, an address on it or somebody
  /// there, and every server below its domain: nothing is taken from it or
  /// sent to it any more, its people follow nobody here and are followed by
  /// nobody, and what it reported goes. Returns the domain; null where [server] names none, or
  /// this instance.
  Future<String?> blockServer(Session session, String server) async {
    final federation = _server(session);
    final domain = domainOf(server);
    if (domain == null ||
        [federation.addresses.origin.host, federation.accountDomain].any(
          (own) => own == domain || own.endsWith('.$domain'),
        )) {
      return null;
    }
    await session.db.transaction((transaction) async {
      await federation.blockDomain(session.federation(transaction), domain);
      // DELETE FROM "federation_report" WHERE "host" = $1 OR "host" LIKE $2
      await FederationReport.db.deleteWhere(
        session,
        where: (t) => t.host.equals(domain) | t.host.like('%.$domain'),
        transaction: transaction,
      );
      await forgetServer(session, domain, transaction: transaction);
    });
    return domain;
  }

  /// Has to do with [server] again; who followed somebody here from there
  /// has to ask anew.
  Future<void> unblockServer(Session session, String server) async {
    final domain = domainOf(server);
    if (domain != null) {
      await _server(session).unblockDomain(session.federation(), domain);
    }
  }
}

/// The domain [text] names, as somebody may type or paste it:
/// `mastodon.example`, `https://mastodon.example/@bob`,
/// `@bob@mastodon.example`; null for none.
String? domainOf(String text) {
  final trimmed = text.trim().toLowerCase();
  final host = trimmed.contains('://')
      ? Uri.tryParse(trimmed)?.host
      : trimmed.split('/').first.split('@').last;
  return host != null &&
          host.length <= 253 &&
          RegExp(r'^[a-z0-9-]+(\.[a-z0-9-]+)*\.[a-z][a-z0-9-]+$').hasMatch(host)
      ? host
      : null;
}
