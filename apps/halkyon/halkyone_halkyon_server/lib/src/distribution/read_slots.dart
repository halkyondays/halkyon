import 'dart:async';

/// How many answers are read from the repositories at a time: each runs git,
/// and anybody may ask. One network has at most [ofOne] of the [atOnce] at a
/// time, so that nobody keeps the others from theirs; who finds none free
/// waits for one, as long as [patience].
final class ReadSlots({
  final int atOnce = 8,
  final int ofOne = 4,
  final int waitingOfOne = 16,
  final int waitingInAll = 256,
  final Duration patience = const Duration(seconds: 10),
}) {
  final _running = <String, int>{};
  final _waiting = <({String network, Completer<bool> turn})>[];

  int get _runningInAll =>
      _running.values.fold(0, (sum, running) => sum + running);

  bool _hasRoom(String network) =>
      _runningInAll < atOnce && (_running[network] ?? 0) < ofOne;

  void _begin(String network) =>
      _running[network] = (_running[network] ?? 0) + 1;

  void _end(String network) {
    final left = _running[network]! - 1;
    if (left == 0) {
      _running.remove(network);
    } else {
      _running[network] = left;
    }
    // Who waited the longest first, but for those who have all they may.
    for (final each in _waiting.toList()) {
      if (_hasRoom(each.network)) {
        _waiting.remove(each);
        _begin(each.network);
        each.turn.complete(true);
      }
    }
  }

  /// What [read] gives, for somebody at [network]; null where too many read
  /// or wait already, or none was free in time.
  Future<T?> read<T extends Object>(
    String network,
    Future<T> Function() read,
  ) async {
    if (_hasRoom(network)) {
      _begin(network);
    } else if (!await _turnOf(network)) {
      return null;
    }
    try {
      return await read();
    } finally {
      _end(network);
    }
  }

  Future<bool> _turnOf(String network) async {
    if (_waiting.length >= waitingInAll ||
        _waiting.where((each) => each.network == network).length >=
            waitingOfOne) {
      return false;
    }
    final own = (network: network, turn: Completer<bool>());
    _waiting.add(own);
    return await own.turn.future.timeout(
      patience,
      onTimeout: () {
        _waiting.remove(own);
        return false;
      },
    );
  }
}
