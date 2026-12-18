import 'sensor_health.dart';

class SensorReading {
  const SensorReading({
    required this.name,
    required this.value,
    required this.unit,
    required this.health,
    required this.timestamp,
  });

  final String name;
  final double value;
  final String unit;
  final SensorHealth health;
  final DateTime timestamp;
}

