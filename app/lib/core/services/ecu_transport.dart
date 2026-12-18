import 'dart:typed_data';

import '../models/connection_models.dart';

abstract class EcuTransport {
  ConnectionType get type;

  Stream<Uint8List> get incomingBytes;

  Stream<EcuConnectionStatus> get status;

  Future<List<EcuConnectionDevice>> discover();

  Future<void> connect(
    EcuConnectionDevice device, {
    SerialPortSettings settings = const SerialPortSettings(),
  });

  Future<void> write(Uint8List bytes);

  Future<void> disconnect();
}
