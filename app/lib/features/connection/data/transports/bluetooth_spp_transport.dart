import 'dart:async';
import 'dart:typed_data';

import 'package:bluetooth_classic/bluetooth_classic.dart';
import 'package:bluetooth_classic/models/device.dart';

import '../../../../core/models/connection_models.dart';
import '../../../../core/services/ecu_transport.dart';

class BluetoothSppTransport implements EcuTransport {
  static const _sppUuid = '00001101-0000-1000-8000-00805f9b34fb';

  final BluetoothClassic _bluetooth = BluetoothClassic();
  final _bytes = StreamController<Uint8List>.broadcast();
  final _status = StreamController<EcuConnectionStatus>.broadcast();
  final Map<String, Device> _devices = {};

  StreamSubscription<Uint8List>? _dataSubscription;
  StreamSubscription<int>? _statusSubscription;
  StreamSubscription<Device>? _scanSubscription;

  @override
  ConnectionType get type => ConnectionType.bluetooth;

  @override
  Stream<Uint8List> get incomingBytes => _bytes.stream;

  @override
  Stream<EcuConnectionStatus> get status => _status.stream;

  @override
  Future<List<EcuConnectionDevice>> discover() async {
    final granted = await _bluetooth.initPermissions();
    if (!granted) throw StateError('Permisos Bluetooth rechazados.');

    final paired = await _bluetooth.getPairedDevices();
    for (final device in paired) {
      _devices[device.address] = device;
    }
    await _scanSubscription?.cancel();
    _scanSubscription = _bluetooth.onDeviceDiscovered().listen((device) {
      _devices[device.address] = device;
    });
    await _bluetooth.startScan();
    await Future<void>.delayed(const Duration(seconds: 3));
    await _bluetooth.stopScan();

    return _devices.values
        .map(
          (device) => EcuConnectionDevice(
            id: device.address,
            name: device.name?.trim().isNotEmpty == true
                ? device.name!
                : device.address,
            type: type,
            description: device.address,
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
      final granted = await _bluetooth.initPermissions();
      if (!granted) throw StateError('Permisos Bluetooth rechazados.');
      final connected = await _bluetooth.connect(device.id, _sppUuid);
      if (!connected)
        throw StateError('No se pudo abrir el canal Bluetooth SPP.');

      await _dataSubscription?.cancel();
      _dataSubscription = _bluetooth.onDeviceDataReceived().listen(
            _bytes.add,
            onError: (_) => _status.add(EcuConnectionStatus.error),
          );
      await _statusSubscription?.cancel();
      _statusSubscription = _bluetooth.onDeviceStatusChanged().listen((value) {
        if (value == Device.connected) {
          _status.add(EcuConnectionStatus.connected);
        } else if (value == Device.connecting) {
          _status.add(EcuConnectionStatus.connecting);
        } else {
          _status.add(EcuConnectionStatus.disconnected);
        }
      });
      _status.add(EcuConnectionStatus.connected);
    } catch (_) {
      _status.add(EcuConnectionStatus.error);
      rethrow;
    }
  }

  @override
  Future<void> write(Uint8List bytes) async {
    final written = await _bluetooth.writeBytes(bytes);
    if (!written) throw StateError('Bluetooth no pudo enviar el frame.');
  }

  @override
  Future<void> disconnect() async {
    await _dataSubscription?.cancel();
    await _statusSubscription?.cancel();
    _dataSubscription = null;
    _statusSubscription = null;
    await _bluetooth.disconnect();
    _status.add(EcuConnectionStatus.disconnected);
  }
}
