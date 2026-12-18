import '../../../../core/models/engine_telemetry.dart';
import '../../../../core/models/sensor_health.dart';
import '../../../../core/models/sensor_reading.dart';

class SensorMapper {
  static List<SensorReading> fromTelemetry(EngineTelemetry t) {
    return [
      SensorReading(
        name: 'RPM',
        value: t.rpm,
        unit: 'rpm',
        health: _range(t.rpm, warnMin: 750, warnMax: 6200, errMin: 600, errMax: 6800),
        timestamp: t.timestamp,
      ),
      SensorReading(
        name: 'MAP',
        value: t.mapKpa,
        unit: 'kPa',
        health: _range(t.mapKpa, warnMin: 25, warnMax: 100, errMin: 18, errMax: 110),
        timestamp: t.timestamp,
      ),
      SensorReading(
        name: 'TPS',
        value: t.tpsPercent,
        unit: '%',
        health: _range(t.tpsPercent, warnMin: 2, warnMax: 95, errMin: 0, errMax: 100),
        timestamp: t.timestamp,
      ),
      SensorReading(
        name: 'Temp. Motor',
        value: t.coolantTempC,
        unit: '°C',
        health: _range(t.coolantTempC, warnMin: 70, warnMax: 100, errMin: 55, errMax: 108),
        timestamp: t.timestamp,
      ),
      SensorReading(
        name: 'Temp. Admision',
        value: t.intakeTempC,
        unit: '°C',
        health: _range(t.intakeTempC, warnMin: 20, warnMax: 45, errMin: 10, errMax: 60),
        timestamp: t.timestamp,
      ),
      SensorReading(
        name: 'Lambda',
        value: t.lambda,
        unit: '?',
        health: _range(t.lambda, warnMin: 0.9, warnMax: 1.1, errMin: 0.82, errMax: 1.2),
        timestamp: t.timestamp,
      ),
      SensorReading(
        name: 'Bateria',
        value: t.batteryVoltage,
        unit: 'V',
        health: _range(t.batteryVoltage, warnMin: 12.5, warnMax: 14.6, errMin: 11.8, errMax: 15),
        timestamp: t.timestamp,
      ),
    ];
  }

  static SensorHealth _range(
    double value, {
    required double warnMin,
    required double warnMax,
    required double errMin,
    required double errMax,
  }) {
    if (value < errMin || value > errMax) {
      return SensorHealth.error;
    }
    if (value < warnMin || value > warnMax) {
      return SensorHealth.warning;
    }
    return SensorHealth.ok;
  }
}

