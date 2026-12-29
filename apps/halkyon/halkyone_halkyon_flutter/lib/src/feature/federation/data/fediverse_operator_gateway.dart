import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_flutter/src/feature/federation/model/fediverse_report.dart';

/// What the instance's operators do about other servers, on the signed-in
/// person's session; refused to anyone else. Tests replace it with a fake.
abstract interface class FediverseOperatorGateway() {
  /// How many reports wait and servers are blocked.
  Future<FediverseOverview> overview();

  /// The reports that wait, the longest waiting first, [reportsPageSize]
  /// from [offset] on.
  Future<List<FediverseReport>> reports({required int offset});

  /// Takes the report [id] off the list, for good.
  Future<void> settle(int id);

  /// The servers blocked, in order.
  Future<List<String>> blockedServers();

  /// Blocks the server [name] names and every one below its domain; returns
  /// that domain, null where [name] names none, or the instance's own.
  Future<String?> blockServer(String name);

  /// Has to do with [server] again.
  Future<void> unblockServer(String server);
}

/// [FediverseOperatorGateway] on the instance's `federationOperator`
/// endpoint.
class ServerpodFediverseOperatorGateway(final protocol.Client _client)
    implements FediverseOperatorGateway {
  @override
  Future<FediverseOverview> overview() async {
    final overview = await _client.federationOperator.overview();
    return FediverseOverview(
      federates: overview.federates,
      reports: overview.reports,
      blockedServers: overview.blockedServers,
    );
  }

  @override
  Future<List<FediverseReport>> reports({required int offset}) async => [
    for (final report in await _client.federationOperator.reports(
      offset: offset,
    ))
      FediverseReport(
        id: report.id,
        receivedAt: report.receivedAt,
        host: report.host,
        text: report.text,
        account: report.account.uuid,
        handle: report.handle,
        about: [
          for (final each in report.about)
            ReportedStudyset(
              title: each.title,
              version: each.version,
              page: Uri.tryParse(each.pageUrl ?? ' '),
            ),
        ],
      ),
  ];

  @override
  Future<void> settle(int id) => _client.federationOperator.settle(id: id);

  @override
  Future<List<String>> blockedServers() =>
      _client.federationOperator.blockedServers();

  @override
  Future<String?> blockServer(String name) =>
      _client.federationOperator.blockServer(name);

  @override
  Future<void> unblockServer(String server) =>
      _client.federationOperator.unblockServer(server);
}
