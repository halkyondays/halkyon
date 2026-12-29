import 'package:halkyone_halkyon_flutter/src/feature/federation/data/fediverse_operator_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/federation/model/fediverse_report.dart';

/// [FediverseOperatorGateway] in memory, on an instance that doesn't
/// federate unless told otherwise.
class FakeFediverseOperatorGateway({
  /// Whether the instance federates.
  final bool federates = false,
}) implements FediverseOperatorGateway {
  /// The reports that wait.
  final waiting = <FediverseReport>[];

  /// The servers blocked.
  final blocked = <String>{};

  /// Whether the instance can't be reached.
  bool isDown = false;

  void _reach() {
    if (isDown) {
      throw Exception('The instance does not answer.');
    }
  }

  @override
  Future<FediverseOverview> overview() async {
    _reach();
    return FediverseOverview(
      federates: federates,
      reports: waiting.length,
      blockedServers: blocked.length,
    );
  }

  @override
  Future<List<FediverseReport>> reports({required int offset}) async {
    _reach();
    return waiting.skip(offset).take(reportsPageSize).toList();
  }

  @override
  Future<void> settle(int id) async {
    _reach();
    waiting.removeWhere((report) => report.id == id);
  }

  @override
  Future<List<String>> blockedServers() async {
    _reach();
    return blocked.toList()..sort();
  }

  @override
  Future<String?> blockServer(String name) async {
    _reach();
    if (!name.contains('.')) {
      return null;
    }
    blocked.add(name);
    waiting.removeWhere((report) => report.host == name);
    return name;
  }

  @override
  Future<void> unblockServer(String server) async {
    _reach();
    blocked.remove(server);
  }
}
