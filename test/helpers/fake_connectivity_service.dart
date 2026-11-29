import 'dart:async';

import 'package:heatsafe_shift/core/network/connectivity_service.dart';


class FakeConnectivityService implements ConnectivityService {
  FakeConnectivityService({required this.connected});

  bool connected;
  final StreamController<bool> _controller = StreamController<bool>.broadcast();

  @override
  Future<bool> isConnected() async => connected;

  @override
  Stream<bool> get onStatusChanged => _controller.stream;

  void emit(bool value) {
    connected = value;
    _controller.add(value);
  }

  Future<void> dispose() => _controller.close();
}
