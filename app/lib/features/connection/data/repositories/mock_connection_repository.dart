import 'dart:async';
import 'dart:math';

import '../../../../core/models/connection_models.dart';
import '../../../../core/services/connection_repository.dart';

class MockConnectionRepository implements ConnectionRepository {
  final _controller = StreamController<EcuConnectionStatus>.broadcast();
  final _random = Random();

  EcuConnectionStatus _status = EcuConnectionStatus.disconnected;

  MockConnectionRepository() {
  }

  @override
  EcuConnectionStatus get currentStatus => _status;

  @override
  Stream<EcuConnectionStatus> watchStatus() async* {
    yield _status;
    yield* _controller.stream;
  }

  @override
  Future<void> connect(ConnectionType type) async {
    if (_status == EcuConnectionStatus.connected ||
        _status == EcuConnectionStatus.connecting) {
      return;
    }

    _setStatus(EcuConnectionStatus.connecting);
    await Future<void>.delayed(const Duration(milliseconds: 1200));

    final failChance = _random.nextDouble();
    if (failChance < 0.12) {
      _setStatus(EcuConnectionStatus.error);
      return;
    }

    _setStatus(EcuConnectionStatus.connected);
  }

  @override
  Future<void> disconnect() async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    _setStatus(EcuConnectionStatus.disconnected);
  }

  void _setStatus(EcuConnectionStatus next) {
    _status = next;
    _controller.add(next);
  }
}

