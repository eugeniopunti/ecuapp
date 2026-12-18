import 'dart:async';
import 'dart:typed_data';

import 'package:usb_serial/usb_serial.dart';

import '../../../../core/models/connection_models.dart';
import '../../../../core/services/ecu_transport.dart';

class UsbSerialTransport implements EcuTransport {
  final _bytes = StreamController<Uint8List>.broadcast();
  final _status = StreamController<EcuConnectionStatus>.broadcast();
  final Map<String, UsbDevice> _devices = {};

  UsbPort? _port;
  StreamSubscription<Uint8List>? _inputSubscription;

  @override
  ConnectionType get type => ConnectionType.usb;

  @override
  Stream<Uint8List> get incomingBytes => _bytes.stream;

  @override
  Stream<EcuConnectionStatus> get status => _status.stream;

  @override
  Future<List<EcuConnectionDevice>> discover() async {
    final devices = await UsbSerial.listDevices();
    _devices
      ..clear()
      ..addEntries(devices.map((device) => MapEntry(_id(device), device)));
    return devices
        .map(
          (device) => EcuConnectionDevice(
            id: _id(device),
            name: device.productName?.trim().isNotEmpty == true
                ? device.productName!
                : 'USB ${device.vid?.toRadixString(16) ?? ''}:${device.pid?.toRadixString(16) ?? ''}',
            type: type,
            description: device.manufacturerName ?? device.deviceName,
          ),
        )
        .toList();
  }

  @override
  Future<void> connect(
    EcuConnectionDevice device, {
    SerialPortSettings settings = const SerialPortSettings(),
  }) async {
    _status.add(EcuConnectionStatus.connecting);
    try {
      final usbDevice = _devices[device.id];
      if (usbDevice == null) {
        throw StateError('El dispositivo USB ya no esta disponible.');
      }
      final port = await usbDevice.create();
      if (port == null || !await port.open()) {
        throw StateError('No se pudo abrir el puerto USB.');
      }
      await port.setPortParameters(
        settings.baudRate,
        settings.dataBits,
        settings.stopBits,
        settings.parity,
      );
      await port.setDTR(true);
      await port.setRTS(true);
      await _inputSubscription?.cancel();
      _inputSubscription = port.inputStream?.listen(
        _bytes.add,
        onError: (_) => _status.add(EcuConnectionStatus.error),
        onDone: () => _status.add(EcuConnectionStatus.disconnected),
      );
      _port = port;
      _status.add(EcuConnectionStatus.connected);
    } catch (_) {
      _status.add(EcuConnectionStatus.error);
      rethrow;
    }
  }

  @override
  Future<void> write(Uint8List bytes) async {
    final port = _port;
    if (port == null) throw StateError('USB no conectado.');
    await port.write(bytes);
  }

  @override
  Future<void> disconnect() async {
    await _inputSubscription?.cancel();
    _inputSubscription = null;
    await _port?.close();
    _port = null;
    _status.add(EcuConnectionStatus.disconnected);
  }

  String _id(UsbDevice device) {
    return '${device.deviceId ?? device.deviceName}:${device.vid}:${device.pid}';
  }
}
