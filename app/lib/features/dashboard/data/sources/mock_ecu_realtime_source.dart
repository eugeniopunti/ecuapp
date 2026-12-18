import 'dart:math';

import 'ecu_realtime_source.dart';

class MockEcuRealtimeSource implements EcuRealtimeSource {
  final _random = Random();
  double _time = 0;
  double _coolantTemp = 76;
  double _intakeTemp = 29;

  @override
  Future<EcuRealtimeRaw> readRealtime() async {
    _time += 0.5;

    final throttleBase = 25 + 22 * sin(_time / 3) + _random.nextDouble() * 6;
    final tps = throttleBase.clamp(2.0, 92.0);

    final rpm =
        (900 + tps * 48 + 130 * sin(_time * 1.7) + _noise(45)).clamp(780, 6200);
    final map = (30 + tps * 0.82 + rpm * 0.002 + _noise(1.8)).clamp(24, 102);

    _coolantTemp = (_coolantTemp + 0.02 + _noise(0.05)).clamp(74, 96);
    _intakeTemp = (_intakeTemp + _noise(0.07)).clamp(24, 41);

    final lambda = (1 + _noise(0.025)).clamp(0.88, 1.12);
    final afr = lambda * 14.7;
    final injt =
        (1.6 + tps * 0.035 + rpm * 0.00018 + _noise(0.08)).clamp(1.2, 9.5);
    final dbtdc =
        (10 + rpm * 0.0025 + (1 - lambda) * 18 + _noise(0.6)).clamp(6, 34);

    return EcuRealtimeRaw(
      rpm: rpm.round(),
      tps: tps.round(),
      map: map.round(),
      mat: _intakeTemp.round(),
      et: _coolantTemp.round(),
      dbtdc: (dbtdc * 10).round(),
      injt: (injt * 1000).round(),
      afrs: afr.round(),
    );
  }

  double _noise(double amplitude) {
    return (_random.nextDouble() - 0.5) * amplitude * 2;
  }
}
