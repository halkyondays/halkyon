import 'dart:async';

import 'package:halkyone_halkyon_flutter/src/feature/federation/data/fediverse_operator_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/federation/model/fediverse_report.dart';

/// What the instance's operators do about other servers: the reports those
/// sent, and which of them are blocked. Each throws where the instance
/// doesn't answer, or the person doesn't operate it.
class FediverseOperatorRepository(final FediverseOperatorGateway _gateway) {
  final _changes = StreamController<void>.broadcast();

  /// Every change made through this repository, for what counts to count
  /// anew.
  Stream<void> get changes => _changes.stream;

  /// How many reports wait and servers are blocked.
  Future<FediverseOverview> overview() => _gateway.overview();

  /// The reports that wait, the longest waiting first, a page from [offset]
  /// on.
  Future<List<FediverseReport>> reports({int offset = 0}) =>
      _gateway.reports(offset: offset);

  /// Takes [report] off the list, for good, whatever was done about it.
  Future<void> settle(FediverseReport report) =>
      _changing(_gateway.settle(report.id));

  /// The servers blocked, in order.
  Future<List<String>> blockedServers() => _gateway.blockedServers();

  /// Blocks the server [name] names, as somebody may type or paste it, and
  /// every one below its domain: its people follow nobody here any more, and
  /// what it reported goes. Returns the domain; null where [name] names
  /// none, or the instance's own.
  Future<String?> blockServer(String name) =>
      _changing(_gateway.blockServer(name.trim()));

  /// Has to do with [server] again.
  Future<void> unblockServer(String server) =>
      _changing(_gateway.unblockServer(server));

  Future<T> _changing<T>(Future<T> change) async {
    final made = await change;
    if (!_changes.isClosed) {
      _changes.add(null);
    }
    return made;
  }

  /// Closes [changes]; the owner calls it as it closes.
  Future<void> dispose() async {
    // Not awaited: a broadcast stream's close completes in the root zone,
    // which a widget test's fake clock never reaches.
    unawaited(_changes.close());
  }
}
