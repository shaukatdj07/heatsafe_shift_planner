import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'connectivity_service.dart';

enum ConnectivityStatus { online, offline }

class ConnectivityCubit extends Cubit<ConnectivityStatus> {
  ConnectivityCubit(this._service) : super(ConnectivityStatus.online) {
    _subscription = _service.onStatusChanged.listen(_update);
    _service.isConnected().then(_update);
  }

  final ConnectivityService _service;
  late final StreamSubscription<bool> _subscription;

  void _update(bool connected) {
    if (isClosed) return;
    emit(connected ? ConnectivityStatus.online : ConnectivityStatus.offline);
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
