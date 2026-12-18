import 'dart:async';

import '../../../../core/contracts/ecu_serial_contract.dart';
import '../../../../core/models/engine_telemetry.dart';
import '../../../../core/services/telemetry_repository.dart';
import '../sources/ecu_realtime_source.dart';

class ContractTelemetryRepository implements TelemetryRepository {
  ContractTelemetryRepository(this._source) {
    _controller = StreamController<EngineTelemetry>.broadcast(
      onListen: _start,
      onCancel: _stop,
    );
  }

  final EcuRealtimeSource _source;
  late final StreamController<EngineTelemetry> _controller;
  Timer? _timer;

  @override
  Stream<EngineTelemetry> watchTelemetry() => _controller.stream;

  void _start() {
    _tick();
    _timer ??=
        Timer.periodic(const Duration(milliseconds: 500), (_) => _tick());
  }

  void _stop() {
    if (!_controller.hasListener) {
      _timer?.cancel();
      _timer = null;
    }
  }

  Future<void> _tick() async {
    final raw = await _source.readRealtime();
    final afr = raw.afrs / EcuSerialContract.afrsScale;

    final telemetry = EngineTelemetry(
      timestamp: DateTime.now(),
      rpm: raw.rpm.toDouble(),
      mapKpa: raw.map.toDouble(),
      tpsPercent: raw.tps.toDouble(),
      coolantTempC: raw.et.toDouble(),
      intakeTempC: raw.mat.toDouble(),
      lambda: afr / 14.7,
      batteryVoltage: 13.8,
      injectionMs: raw.injt / 1000.0,
      ignitionAdvanceDeg: raw.dbtdc / EcuSerialContract.dbtdcScale,
    );

    _controller.add(telemetry);
  }
}
