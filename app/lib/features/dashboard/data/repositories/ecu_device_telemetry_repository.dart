import '../../../../core/contracts/ecu_serial_contract.dart';
import '../../../../core/models/ecu_device_snapshot.dart';
import '../../../../core/models/engine_telemetry.dart';
import '../../../../core/protocol/ecu_commands.dart';
import '../../../../core/services/ecu_device_repository.dart';
import '../../../../core/services/telemetry_repository.dart';

class EcuDeviceTelemetryRepository implements TelemetryRepository {
  EcuDeviceTelemetryRepository(this._ecuDeviceRepository);

  final EcuDeviceRepository _ecuDeviceRepository;

  @override
  Stream<EngineTelemetry> watchTelemetry() {
    return _ecuDeviceRepository
        .watchSnapshot()
        .where((snapshot) => snapshot.realtimeValues.isNotEmpty)
        .map(_toTelemetry);
  }

  EngineTelemetry _toTelemetry(EcuDeviceSnapshot snapshot) {
    final values = snapshot.realtimeValues;
    final afr = _read(values, EcuCommands.afrMeasured, 147) /
        EcuSerialContract.afrsScale;

    return EngineTelemetry(
      timestamp: DateTime.now(),
      rpm: _read(values, EcuCommands.rpm, 0).toDouble(),
      mapKpa: _read(values, EcuCommands.map, 0).toDouble(),
      tpsPercent: _read(values, EcuCommands.tps, 0).toDouble(),
      coolantTempC: _read(values, EcuCommands.engineTemp, 0).toDouble(),
      intakeTempC: _read(values, EcuCommands.mat, 0).toDouble(),
      lambda: afr / 14.7,
      batteryVoltage: 13.8,
      injectionMs: _read(values, EcuCommands.injectionPulse, 0) / 1000.0,
      ignitionAdvanceDeg: _read(values, EcuCommands.ignitionAdvance, 0) /
          EcuSerialContract.dbtdcScale,
    );
  }

  int _read(Map<int, int> values, int command, int fallback) {
    return values[command] ?? fallback;
  }
}
