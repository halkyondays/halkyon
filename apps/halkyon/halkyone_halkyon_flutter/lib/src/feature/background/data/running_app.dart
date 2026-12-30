import 'dart:async';
import 'dart:developer';
import 'dart:io';

/// How a second Halkyon started on Linux finds the one running in the
/// background: a socket in the person's own folder. Not a name on the session
/// bus, which a snap may only take with the Store's leave.
class RunningApp(final String _path) {
  ServerSocket? _socket;

  InternetAddress get _address =>
      InternetAddress(_path, type: InternetAddressType.unix);

  bool get _isThere =>
      FileSystemEntity.typeSync(_path) != FileSystemEntityType.notFound;

  /// Has the running one show its window; whether there is one.
  Future<bool> show() async {
    if (!_isThere) {
      return false;
    }
    try {
      final socket = await Socket.connect(
        _address,
        0,
        timeout: const Duration(seconds: 1),
      );
      await socket.close();
      socket.destroy();
      return true;
    } on SocketException {
      // Left by one that ended without closing it.
      return false;
    }
  }

  /// Calls [asked] whenever another one is started.
  Future<void> listen(Future<void> Function() asked) async {
    if (_socket != null) {
      return;
    }
    try {
      if (_isThere) {
        await File(_path).delete();
      }
      _socket = await ServerSocket.bind(_address, 0)
        ..listen((socket) {
          socket.destroy();
          unawaited(asked());
        });
    } on IOException catch (error) {
      log('A second one starts beside: $error', name: 'halkyon.background');
    }
  }

  /// Stops answering.
  Future<void> close() async {
    await _socket?.close();
    _socket = null;
  }
}
