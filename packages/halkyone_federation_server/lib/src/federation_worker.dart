import 'dart:async';

import 'package:halkyone_federation/halkyone_federation.dart';
import 'package:halkyone_federation_server/src/federation.dart';
import 'package:halkyone_federation_server/src/federation_context.dart';
import 'package:serverpod/serverpod.dart';

/// Delivers what a pod's actors sent, and forgets what is of no more use.
/// Each process of a host may run one: no delivery is taken by two.
final class FederationWorker {
  /// Starts delivering for a pod, which has started. A process that sends
  /// something delivers it at once; what others left, and what is to be
  /// tried again, it looks for after each `interval`.
  FederationWorker.start(
    this._pod, {
    Duration interval = const Duration(seconds: 5),
    this.batch = 20,
  }) : _server = HalkyoneFederation.of(_pod) {
    _server.onDeliveriesQueued = _wakeSoon;
    _deliveries = Timer.periodic(interval, (_) => _wake());
    _pruning = Timer.periodic(const Duration(hours: 1), (_) => _prune());
    _wake();
    _prune();
  }

  final Serverpod _pod;
  final FederationServer<FederationContext> _server;

  /// How many deliveries are made at once.
  final int batch;

  late final Timer _deliveries;
  late final Timer _pruning;
  Timer? _soon;
  Future<void>? _delivering;
  Future<void>? _pruned;
  var _isStopped = false;

  /// Something was queued, in a transaction that likely holds in a moment.
  void _wakeSoon() {
    if (!_isStopped) {
      _soon ??= Timer(const Duration(milliseconds: 200), () {
        _soon = null;
        _wake();
      });
    }
  }

  void _wake() => _delivering ??= _deliver().whenComplete(
    () => _delivering = null,
  );

  Future<void> _deliver() => _unfailing(() async {
    while (!_isStopped &&
        await _server.deliverDue(_inSession, limit: batch) == batch) {}
  });

  void _prune() => _pruned ??= _unfailing(
    () => _inSession(_server.prune),
  ).whenComplete(() => _pruned = null);

  Future<void> _inSession(
    Future<void> Function(FederationContext context) action,
  ) => _pod.withSession((session) => action(session.federation()));

  /// Runs [action], whose failure its session logs, and which ends nothing: it
  /// runs again.
  Future<void> _unfailing(Future<void> Function() action) async {
    try {
      await action();
    } on Object catch (_) {
      // Logged by the session it ran in.
    }
  }

  /// Stops, once what is being delivered is.
  Future<void> stop() async {
    _isStopped = true;
    _server.onDeliveriesQueued = null;
    _deliveries.cancel();
    _pruning.cancel();
    _soon?.cancel();
    await _delivering;
    await _pruned;
  }
}
