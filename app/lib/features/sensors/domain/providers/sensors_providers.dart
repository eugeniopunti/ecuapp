import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/sensor_reading.dart';
import '../../../dashboard/domain/providers/dashboard_providers.dart';
import '../../data/mappers/sensor_mapper.dart';

final sensorReadingsProvider = Provider<List<SensorReading>>((ref) {
  final telemetry = ref.watch(currentTelemetryProvider);
  return SensorMapper.fromTelemetry(telemetry);
});

