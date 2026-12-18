import '../models/engine_telemetry.dart';

abstract class TelemetryRepository {
  Stream<EngineTelemetry> watchTelemetry();
}

