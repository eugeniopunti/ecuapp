import '../models/connection_models.dart';

abstract class ConnectionRepository {
  EcuConnectionStatus get currentStatus;

  Stream<EcuConnectionStatus> watchStatus();

  Future<void> connect(ConnectionType type);

  Future<void> disconnect();
}

