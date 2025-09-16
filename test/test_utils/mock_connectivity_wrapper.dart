import 'dart:async';

import 'package:connectivity_plus_wrapper/connectivity_plus_wrapper.dart';
import 'package:mocktail/mocktail.dart';

class MockConnectivityWrapper extends Mock implements ConnectivityWrapper {
  final StreamController<ConnectionStatus> _statusController =
      StreamController<ConnectionStatus>.broadcast();

  void setStatus(ConnectionStatus status) {
    _statusController.add(status);
  }

  @override
  Stream<ConnectionStatus> get onStatusChange => _statusController.stream;

  @override
  Future<ConnectionStatus> get currentStatus async => ConnectionStatus.connected;

  @override
  Future<bool> get isReallyConnected async => true;
  @override
  void dispose() {
    _statusController.close();
  }
}