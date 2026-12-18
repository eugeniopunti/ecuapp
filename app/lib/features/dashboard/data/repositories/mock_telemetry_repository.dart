import 'dart:async';
import 'dart:math';

import '../../../../core/models/engine_telemetry.dart';
import '../../../../core/services/telemetry_repository.dart';

class MockTelemetryRepository implements TelemetryRepository {
  MockTelemetryRepository() {
    _controller = StreamController<EngineTelemetry>.broadcast(
      onListen: _start,
      onCancel: _stop,
    );
  }

  late final StreamController<EngineTelemetry> _controller;
  Timer? _timer;
  final _random = Random();

  double _time = 0;
  double _coolantTemp = 76;
  double _intakeTemp = 29;

  @override
  Stream<EngineTelemetry> watchTelemetry() => _controller.stream;

  void _start() {
    _emit();
    _timer ??= Timer.periodic(const Duration(milliseconds: 500), (_) {
      _emit();
    });
  }

  void _stop() {
    if (!_controller.hasListener) {
      _timer?.cancel();
      _timer = null;
    }
  }

  void _emit() {
    _time += 0.5;

    final throttleBase = 25 + 22 * sin(_time / 3) + _random.nextDouble() * 6;
    final tps = throttleBase.clamp(2.0, 92.0);

    final rpm = (900 + tps * 48 + 130 * sin(_time * 1.7) + _noise(45)).clamp(
      780,
      6200,
    );

    final map = (30 + tps * 0.82 + rpm * 0.002 + _noise(1.8)).clamp(24, 102);

    _coolantTemp = (_coolantTemp + 0.02 + _noise(0.05)).clamp(74, 96);
    _intakeTemp = (_intakeTemp + _noise(0.07)).clamp(24, 41);

    final lambda = (1 + _noise(0.025)).clamp(0.88, 1.12);
    final battery =
        (13.8 + 0.25 * sin(_time / 5) + _noise(0.06)).clamp(12.7, 14.6);
    final injectionMs =
        (1.6 + tps * 0.035 + rpm * 0.00018 + _noise(0.08)).clamp(
      1.2,
      9.5,
    );
    final ignition =
        (10 + rpm * 0.0025 + (1 - lambda) * 18 + _noise(0.6)).clamp(
      6,
      34,
    );

    final telemetry = EngineTelemetry(
      timestamp: DateTime.now(),
      rpm: rpm.toDouble(),
      mapKpa: map.toDouble(),
      tpsPercent: tps.toDouble(),
      coolantTempC: _coolantTemp.toDouble(),
      intakeTempC: _intakeTemp.toDouble(),
      lambda: lambda.toDouble(),
      batteryVoltage: battery.toDouble(),
      injectionMs: injectionMs.toDouble(),
      ignitionAdvanceDeg: ignition.toDouble(),
    );

    _controller.add(telemetry);
  }

  double _noise(double amplitude) {
    return (_random.nextDouble() - 0.5) * amplitude * 2;
  }
}
