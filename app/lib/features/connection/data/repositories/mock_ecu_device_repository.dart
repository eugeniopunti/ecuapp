import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import '../../../../core/contracts/ecu_serial_contract.dart';
import '../../../../core/models/calibration_map.dart';
import '../../../../core/models/connection_models.dart';
import '../../../../core/models/control_settings.dart';
import '../../../../core/models/ecu_device_snapshot.dart';
import '../../../../core/models/telemetry_event.dart';
import '../../../../core/protocol/ecu_commands.dart';
import '../../../../core/protocol/ecu_frame.dart';
import '../../../../core/protocol/ecu_protocol_codec.dart';
import '../../../../core/services/ecu_device_repository.dart';
import '../../../../core/services/ecu_transport.dart';
import '../../../maps/data/repositories/maps_repository.dart';
import '../transports/bluetooth_spp_transport.dart';
import '../transports/usb_serial_transport.dart';

class MockEcuDeviceRepository implements EcuDeviceRepository {
  MockEcuDeviceRepository() : _snapshot = EcuDeviceSnapshot.empty {
    final mock = _MockEcuProtocolTransport();
    _transports = {
      ConnectionType.usb: UsbSerialTransport(),
      ConnectionType.bluetooth: BluetoothSppTransport(),
      ConnectionType.mock: mock,
    };
    _transport = mock;
    _bindTransport(mock);
  }

  late final Map<ConnectionType, EcuTransport> _transports;
  late EcuTransport _transport;
  final EcuProtocolDecoder _decoder = EcuProtocolDecoder();
  final StreamController<EcuDeviceSnapshot> _snapshotController =
      StreamController<EcuDeviceSnapshot>.broadcast();
  final StreamController<EcuConnectionInfo> _connectionController =
      StreamController<EcuConnectionInfo>.broadcast();
  final StreamController<TelemetryEvent> _eventController =
      StreamController<TelemetryEvent>.broadcast();
  EcuDeviceSnapshot _snapshot;
  EcuConnectionInfo _connection = EcuConnectionInfo.disconnected;
  StreamSubscription<Uint8List>? _bytesSubscription;
  StreamSubscription<EcuConnectionStatus>? _statusSubscription;
  int _sequence = 0;
  final Map<int, Set<int>> _receivedTableCells = {
    for (final command in EcuCommands.tables) command: <int>{},
  };

  @override
  Stream<EcuDeviceSnapshot> watchSnapshot() async* {
    yield _snapshot;
    yield* _snapshotController.stream;
  }

  @override
  Stream<EcuConnectionInfo> watchConnection() async* {
    yield _connection;
    yield* _connectionController.stream;
  }

  @override
  Stream<TelemetryEvent> watchEvents() => _eventController.stream;

  @override
  Future<List<EcuConnectionDevice>> discover(ConnectionType type) async {
    final transport = _transports[type];
    if (transport == null) return const [];
    return transport.discover();
  }

  @override
  Future<void> connect(
    EcuConnectionDevice device, {
    SerialPortSettings settings = const SerialPortSettings(),
  }) async {
    await disconnect();
    final transport = _transports[device.type];
    if (transport == null) {
      throw StateError('Transporte no disponible.');
    }
    _transport = transport;
    _bindTransport(transport, device: device);
    _setConnection(
      EcuConnectionInfo(
        status: EcuConnectionStatus.connecting,
        type: device.type,
        device: device,
      ),
    );
    await transport.connect(device, settings: settings);
    _setConnection(
      EcuConnectionInfo(
        status: EcuConnectionStatus.connected,
        type: device.type,
        device: device,
      ),
    );
  }

  @override
  Future<void> disconnect() async {
    await _transport.disconnect();
    await _bytesSubscription?.cancel();
    await _statusSubscription?.cancel();
    _bytesSubscription = null;
    _statusSubscription = null;
    _setConnection(EcuConnectionInfo.disconnected);
  }

  @override
  Future<EcuDeviceSnapshot> requestAll() async {
    _beginConfigurationRead();

    for (final command in EcuCommands.realtime) {
      await _transport.write(EcuProtocolCodec.readRequest(command));
    }
    await _requestStoredValues();
    await _waitForConfiguration();
    _publish(_snapshot.copyWith(isSyncing: false, lastSyncAt: DateTime.now()));
    if (_transport is _MockEcuProtocolTransport) {
      (_transport as _MockEcuProtocolTransport).startRealtime();
    }
    return _snapshot;
  }

  @override
  Future<EcuDeviceSnapshot> requestStoredConfiguration() async {
    _beginConfigurationRead();
    await _requestStoredValues();
    await _waitForConfiguration();
    _publish(_snapshot.copyWith(isSyncing: false, lastSyncAt: DateTime.now()));
    return _snapshot;
  }

  @override
  Future<void> stopRealtime() async {
    if (_transport is _MockEcuProtocolTransport) {
      (_transport as _MockEcuProtocolTransport).stopRealtime();
    }
  }

  Future<void> _requestStoredValues() async {
    for (final command in EcuCommands.sensorCalibration) {
      await _transport.write(EcuProtocolCodec.readRequest(command));
    }
    for (final command in EcuCommands.parameters) {
      await _transport.write(EcuProtocolCodec.readRequest(command));
    }
    for (final command in EcuCommands.tables) {
      await _transport.write(EcuProtocolCodec.readRequest(command));
    }
  }

  @override
  Future<void> writeControlSettings(ControlSettings settings) async {
    final values = <int, int>{
      EcuCommands.engineTempScale: settings.engineTempScale,
      EcuCommands.matScale: settings.matScale,
      EcuCommands.mapScale: settings.mapScale,
      EcuCommands.tpsScale: settings.tpsScale,
      EcuCommands.engineTempOffset: settings.engineTempOffset,
      EcuCommands.matOffset: settings.matOffset,
      EcuCommands.mapOffset: settings.mapOffset,
      EcuCommands.tpsOffset: settings.tpsOffset,
      EcuCommands.rpmLimit: settings.rpmLimit,
      EcuCommands.mapLimit: settings.mapLimit,
      EcuCommands.idleRpm: settings.idleRpm,
      EcuCommands.idleKd: settings.idleKd,
      EcuCommands.idleKp: settings.idleKp,
      EcuCommands.coilDwell: settings.coilDwell,
      EcuCommands.injectorOpenTime: settings.injectorOpenTime,
      EcuCommands.injectorFlow: settings.injectorFlow,
      EcuCommands.turboPwmMultiplier: settings.turboPwmMultiplier,
      EcuCommands.accelEnrichment: settings.accelEnrichment,
    };
    for (final entry in values.entries) {
      await writeParameter(entry.key, entry.value);
    }
  }

  @override
  Future<void> writeCalibrationMaps({
    required CalibrationMap injectionMap,
    required CalibrationMap ignitionMap,
    required CalibrationMap afrMap,
    required CalibrationMap turboPwmMap,
  }) async {
    await _writeMap(EcuCommands.tableVe, injectionMap);
    await _writeMap(EcuCommands.tableIgnition, ignitionMap);
    await _writeMap(EcuCommands.tableAfrTarget, afrMap);
    await _writeMap(EcuCommands.tableTurboPwm, turboPwmMap);
  }

  Future<void> _writeMap(int command, CalibrationMap map) async {
    for (int row = 0; row < map.rowCount; row++) {
      for (int column = 0; column < map.columnCount; column++) {
        await writeTableCell(
          command: command,
          row: row,
          column: column,
          value: _encodeTableValue(command, row, column, map),
        );
      }
    }
  }

  @override
  Future<void> writeParameter(int command, int value) async {
    await _transport.write(EcuProtocolCodec.writeInt32(command, value));
  }

  @override
  Future<void> writeTableCell({
    required int command,
    required int row,
    required int column,
    required int value,
  }) async {
    await _transport.write(
      EcuProtocolCodec.writeTableCell(
        command: command,
        row: row,
        column: column,
        value: value,
      ),
    );
  }

  @override
  Future<void> burnToEeprom() async {
    await _transport
        .write(EcuProtocolCodec.readRequest(EcuCommands.burnEeprom));
  }

  void _onBytes(List<int> bytes) {
    for (final frame in _decoder.addBytes(bytes)) {
      _processFrame(frame);
    }
  }

  void _processFrame(EcuFrame frame) {
    final rawValue = frame.payload.length >= 4 ? frame.readInt32() : 0;
    _eventController.add(
      TelemetryEvent(
        timestamp: DateTime.now(),
        sequence: _sequence++,
        command: frame.command,
        rawValue: rawValue,
        transport: _transport.type,
        row: frame.row,
        column: frame.column,
      ),
    );
    if (frame.isInt32) {
      final value = rawValue;
      if (EcuCommands.realtime.contains(frame.command)) {
        _publish(
          _snapshot.copyWith(
            realtimeValues: {..._snapshot.realtimeValues, frame.command: value},
          ),
        );
        return;
      }
      if (EcuCommands.sensorCalibration.contains(frame.command)) {
        _publish(
          _snapshot.copyWith(
            sensorCalibrationValues: {
              ..._snapshot.sensorCalibrationValues,
              frame.command: value,
            },
          ),
        );
        return;
      }
      if (EcuCommands.parameters.contains(frame.command)) {
        _publish(
          _snapshot.copyWith(
            parameterValues: {
              ..._snapshot.parameterValues,
              frame.command: value
            },
          ),
        );
      }
      return;
    }

    if (frame.isTableCell) {
      final row = frame.row;
      final column = frame.column;
      if (row == null || column == null) return;

      final current = _mapForCommand(frame.command);
      if (current == null ||
          row >= current.rowCount ||
          column >= current.columnCount) {
        return;
      }

      final value = _decodeTableValue(
        command: frame.command,
        row: row,
        column: column,
        rowCount: current.rowCount,
        rawValue: frame.readInt32(),
      );
      final updated = current.updateCell(row, column, value);
      _receivedTableCells[frame.command]
          ?.add(row * current.columnCount + column);

      switch (frame.command) {
        case EcuCommands.tableVe:
          _publish(_snapshot.copyWith(injectionMap: updated));
          break;
        case EcuCommands.tableIgnition:
          _publish(_snapshot.copyWith(ignitionMap: updated));
          break;
        case EcuCommands.tableAfrTarget:
          _publish(_snapshot.copyWith(afrMap: updated));
          break;
        case EcuCommands.tableTurboPwm:
          _publish(_snapshot.copyWith(turboPwmMap: updated));
          break;
      }
    }
  }

  CalibrationMap? _mapForCommand(int command) {
    final mock = _transport is _MockEcuProtocolTransport
        ? _transport as _MockEcuProtocolTransport
        : null;
    final defaults = MapsRepository();
    return switch (command) {
      EcuCommands.tableVe =>
        _snapshot.injectionMap ?? mock?.injectionMap ?? defaults.injectionMap,
      EcuCommands.tableIgnition =>
        _snapshot.ignitionMap ?? mock?.ignitionMap ?? defaults.ignitionMap,
      EcuCommands.tableAfrTarget =>
        _snapshot.afrMap ?? mock?.afrMap ?? defaults.afrMap,
      EcuCommands.tableTurboPwm =>
        _snapshot.turboPwmMap ?? mock?.turboPwmMap ?? defaults.turboPwmMap,
      _ => null,
    };
  }

  double _decodeTableValue({
    required int command,
    required int row,
    required int column,
    required int rowCount,
    required int rawValue,
  }) {
    if (!_shouldScaleTableCell(row: row, column: column, rowCount: rowCount)) {
      return rawValue.toDouble();
    }

    return switch (command) {
      EcuCommands.tableVe => rawValue / EcuSerialContract.tableVeScale,
      EcuCommands.tableIgnition =>
        rawValue / EcuSerialContract.tableIgnitionScale,
      EcuCommands.tableAfrTarget => rawValue / EcuSerialContract.tableAfrScale,
      _ => rawValue.toDouble(),
    };
  }

  int _encodeTableValue(int command, int row, int column, CalibrationMap map) {
    final value = map.values[row][column];
    if (!_shouldScaleTableCell(
        row: row, column: column, rowCount: map.rowCount)) {
      return value.round();
    }

    return switch (command) {
      EcuCommands.tableVe => (value * EcuSerialContract.tableVeScale).round(),
      EcuCommands.tableIgnition =>
        (value * EcuSerialContract.tableIgnitionScale).round(),
      EcuCommands.tableAfrTarget =>
        (value * EcuSerialContract.tableAfrScale).round(),
      _ => value.round(),
    };
  }

  bool _shouldScaleTableCell({
    required int row,
    required int column,
    required int rowCount,
  }) {
    return column != 0 && row != rowCount - 1;
  }

  void _publish(EcuDeviceSnapshot next) {
    _snapshot = next;
    _snapshotController.add(next);
  }

  void _beginConfigurationRead() {
    for (final cells in _receivedTableCells.values) {
      cells.clear();
    }
    _publish(
      EcuDeviceSnapshot(
        realtimeValues: _snapshot.realtimeValues,
        sensorCalibrationValues: const {},
        parameterValues: const {},
        injectionMap: null,
        ignitionMap: null,
        afrMap: null,
        turboPwmMap: null,
        isSyncing: true,
        lastSyncAt: _snapshot.lastSyncAt,
      ),
    );
  }

  Future<void> _waitForConfiguration() async {
    final deadline = DateTime.now().add(const Duration(seconds: 10));
    while (DateTime.now().isBefore(deadline)) {
      final tablesComplete = EcuCommands.tables.every(
        (command) => (_receivedTableCells[command]?.length ?? 0) >= 256,
      );
      if (_snapshot.sensorCalibrationValues.length >=
              EcuCommands.sensorCalibration.length &&
          _snapshot.parameterValues.length >= EcuCommands.parameters.length &&
          tablesComplete) {
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    throw TimeoutException(
      'La ECU no completo la lectura de configuracion en 10 segundos.',
    );
  }

  void _bindTransport(
    EcuTransport transport, {
    EcuConnectionDevice? device,
  }) {
    _bytesSubscription?.cancel();
    _statusSubscription?.cancel();
    _bytesSubscription = transport.incomingBytes.listen(_onBytes);
    _statusSubscription = transport.status.listen((status) {
      _setConnection(
        EcuConnectionInfo(
          status: status,
          type: transport.type,
          device: device ?? _connection.device,
        ),
      );
    });
  }

  void _setConnection(EcuConnectionInfo next) {
    _connection = next;
    _connectionController.add(next);
  }
}

class _MockEcuProtocolTransport implements EcuTransport {
  _MockEcuProtocolTransport() {
    final maps = MapsRepository();
    injectionMap = maps.injectionMap;
    ignitionMap = maps.ignitionMap;
    afrMap = maps.afrMap;
    turboPwmMap = maps.turboPwmMap;
  }

  final EcuProtocolDecoder _decoder = EcuProtocolDecoder();
  final StreamController<List<int>> _incoming =
      StreamController<List<int>>.broadcast();
  final StreamController<EcuConnectionStatus> _status =
      StreamController<EcuConnectionStatus>.broadcast();
  final Random _random = Random();
  Timer? _realtimeTimer;
  double _phase = 0;

  late CalibrationMap injectionMap;
  late CalibrationMap ignitionMap;
  late CalibrationMap afrMap;
  late CalibrationMap turboPwmMap;

  final Map<int, int> _realtimeValues = {
    EcuCommands.map: 46,
    EcuCommands.mat: 31,
    EcuCommands.tps: 18,
    EcuCommands.engineTemp: 86,
    EcuCommands.rpm: 1450,
    EcuCommands.ignitionAdvance: 145,
    EcuCommands.injectionPulse: 2600,
    EcuCommands.afrMeasured: 147,
    EcuCommands.idleAfrCorrection: 100,
    EcuCommands.rpmDerivative: 0,
  };

  final Map<int, int> _sensorCalibrationValues = {
    EcuCommands.engineTempScale: 1000,
    EcuCommands.matScale: 1000,
    EcuCommands.mapScale: 1000,
    EcuCommands.tpsScale: 1000,
    EcuCommands.engineTempOffset: 0,
    EcuCommands.matOffset: 0,
    EcuCommands.mapOffset: 0,
    EcuCommands.tpsOffset: 0,
  };

  final Map<int, int> _parameterValues = {
    EcuCommands.rpmLimit: 6800,
    EcuCommands.mapLimit: 180,
    EcuCommands.idleRpm: 900,
    EcuCommands.idleKd: 12,
    EcuCommands.idleKp: 25,
    EcuCommands.coilDwell: 3,
    EcuCommands.injectorOpenTime: 900,
    EcuCommands.injectorFlow: 220,
    EcuCommands.turboPwmMultiplier: 100,
    EcuCommands.accelEnrichment: 8,
    EcuCommands.hallErrorCount: 0,
  };

  @override
  ConnectionType get type => ConnectionType.mock;

  @override
  Stream<Uint8List> get incomingBytes =>
      _incoming.stream.map(Uint8List.fromList);

  @override
  Stream<EcuConnectionStatus> get status => _status.stream;

  @override
  Future<List<EcuConnectionDevice>> discover() async {
    return const [
      EcuConnectionDevice(
        id: 'mock-ecu',
        name: 'ECU simulada',
        type: ConnectionType.mock,
        description: 'Telemetria y configuracion de demostracion',
      ),
    ];
  }

  @override
  Future<void> connect(
    EcuConnectionDevice device, {
    SerialPortSettings settings = const SerialPortSettings(),
  }) async {
    _status.add(EcuConnectionStatus.connecting);
    await Future<void>.delayed(const Duration(milliseconds: 350));
    _status.add(EcuConnectionStatus.connected);
  }

  @override
  Future<void> disconnect() async {
    stopRealtime();
    _status.add(EcuConnectionStatus.disconnected);
  }

  void startRealtime() {
    _realtimeTimer ??= Timer.periodic(
      const Duration(milliseconds: 500),
      (_) => _emitRealtimeTick(),
    );
  }

  void stopRealtime() {
    _realtimeTimer?.cancel();
    _realtimeTimer = null;
  }

  @override
  Future<void> write(Uint8List bytes) async {
    for (final frame in _decoder.addBytes(bytes)) {
      _handleFrame(frame);
    }
  }

  void _emitRealtimeTick() {
    _phase += 0.18;
    final rpm = (1350 + sin(_phase) * 260 + _random.nextInt(70)).round();
    final tps = (18 + sin(_phase * 0.7) * 8 + _random.nextInt(3)).round();
    final map = (42 + tps * 0.8 + sin(_phase * 0.5) * 5).round();
    final engineTemp = min(96, _realtimeValues[EcuCommands.engineTemp]! + 1);
    final mat = (30 + sin(_phase * 0.4) * 2).round();
    final advance = (145 + sin(_phase * 0.9) * 25).round();
    final pulse = (2400 + tps * 18 + sin(_phase) * 110).round();
    final afr = (147 + sin(_phase * 1.4) * 4).round();

    _realtimeValues
      ..[EcuCommands.rpm] = rpm
      ..[EcuCommands.tps] = tps
      ..[EcuCommands.map] = map
      ..[EcuCommands.engineTemp] = engineTemp
      ..[EcuCommands.mat] = mat
      ..[EcuCommands.ignitionAdvance] = advance
      ..[EcuCommands.injectionPulse] = pulse
      ..[EcuCommands.afrMeasured] = afr;

    for (final command in EcuCommands.realtime) {
      final value = _realtimeValues[command];
      if (value != null) {
        _incoming.add(EcuProtocolCodec.writeInt32(command, value));
      }
    }
  }

  void _handleFrame(EcuFrame frame) {
    if (frame.length == 0) {
      _respondToRead(frame.command);
      return;
    }

    if (frame.isInt32) {
      if (EcuCommands.sensorCalibration.contains(frame.command)) {
        _sensorCalibrationValues[frame.command] = frame.readInt32();
      } else {
        _parameterValues[frame.command] = frame.readInt32();
      }
      _incoming
          .add(EcuProtocolCodec.writeInt32(frame.command, frame.readInt32()));
      return;
    }

    if (frame.isTableCell) {
      final row = frame.row;
      final column = frame.column;
      if (row == null || column == null) return;
      final current = _mapForCommand(frame.command);
      if (current == null ||
          row >= current.rowCount ||
          column >= current.columnCount) {
        return;
      }

      final next = current.updateCell(
        row,
        column,
        _decodeTableValue(
          command: frame.command,
          row: row,
          column: column,
          rowCount: current.rowCount,
          rawValue: frame.readInt32(),
        ),
      );
      _setMap(frame.command, next);
      _incoming.add(
        EcuProtocolCodec.writeTableCell(
          command: frame.command,
          row: row,
          column: column,
          value: frame.readInt32(),
        ),
      );
    }
  }

  void _respondToRead(int command) {
    final int? intValue = _realtimeValues[command] ??
        _sensorCalibrationValues[command] ??
        _parameterValues[command];

    if (intValue != null) {
      _incoming.add(EcuProtocolCodec.writeInt32(command, intValue));
      return;
    }

    final map = _mapForCommand(command);
    if (map == null) return;

    for (int row = 0; row < map.rowCount; row++) {
      for (int column = 0; column < map.columnCount; column++) {
        _incoming.add(
          EcuProtocolCodec.writeTableCell(
            command: command,
            row: row,
            column: column,
            value: _encodeTableValue(command, row, column, map),
          ),
        );
      }
    }
  }

  CalibrationMap? _mapForCommand(int command) {
    return switch (command) {
      EcuCommands.tableVe => injectionMap,
      EcuCommands.tableIgnition => ignitionMap,
      EcuCommands.tableAfrTarget => afrMap,
      EcuCommands.tableTurboPwm => turboPwmMap,
      _ => null,
    };
  }

  void _setMap(int command, CalibrationMap map) {
    switch (command) {
      case EcuCommands.tableVe:
        injectionMap = map;
        break;
      case EcuCommands.tableIgnition:
        ignitionMap = map;
        break;
      case EcuCommands.tableAfrTarget:
        afrMap = map;
        break;
      case EcuCommands.tableTurboPwm:
        turboPwmMap = map;
        break;
    }
  }

  int _encodeTableValue(int command, int row, int column, CalibrationMap map) {
    final value = map.values[row][column];
    if (!_shouldScaleTableCell(
        row: row, column: column, rowCount: map.rowCount)) {
      return value.round();
    }

    return switch (command) {
      EcuCommands.tableVe => (value * EcuSerialContract.tableVeScale).round(),
      EcuCommands.tableIgnition =>
        (value * EcuSerialContract.tableIgnitionScale).round(),
      EcuCommands.tableAfrTarget =>
        (value * EcuSerialContract.tableAfrScale).round(),
      _ => value.round(),
    };
  }

  double _decodeTableValue({
    required int command,
    required int row,
    required int column,
    required int rowCount,
    required int rawValue,
  }) {
    if (!_shouldScaleTableCell(row: row, column: column, rowCount: rowCount)) {
      return rawValue.toDouble();
    }

    return switch (command) {
      EcuCommands.tableVe => rawValue / EcuSerialContract.tableVeScale,
      EcuCommands.tableIgnition =>
        rawValue / EcuSerialContract.tableIgnitionScale,
      EcuCommands.tableAfrTarget => rawValue / EcuSerialContract.tableAfrScale,
      _ => rawValue.toDouble(),
    };
  }

  bool _shouldScaleTableCell({
    required int row,
    required int column,
    required int rowCount,
  }) {
    return column != 0 && row != rowCount - 1;
  }
}
