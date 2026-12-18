class EngineTelemetry {
  const EngineTelemetry({
    required this.timestamp,
    required this.rpm,
    required this.mapKpa,
    required this.tpsPercent,
    required this.coolantTempC,
    required this.intakeTempC,
    required this.lambda,
    required this.batteryVoltage,
    required this.injectionMs,
    required this.ignitionAdvanceDeg,
  });

  final DateTime timestamp;
  final double rpm;
  final double mapKpa;
  final double tpsPercent;
  final double coolantTempC;
  final double intakeTempC;
  final double lambda;
  final double batteryVoltage;
  final double injectionMs;
  final double ignitionAdvanceDeg;

  EngineTelemetry copyWith({
    DateTime? timestamp,
    double? rpm,
    double? mapKpa,
    double? tpsPercent,
    double? coolantTempC,
    double? intakeTempC,
    double? lambda,
    double? batteryVoltage,
    double? injectionMs,
    double? ignitionAdvanceDeg,
  }) {
    return EngineTelemetry(
      timestamp: timestamp ?? this.timestamp,
      rpm: rpm ?? this.rpm,
      mapKpa: mapKpa ?? this.mapKpa,
      tpsPercent: tpsPercent ?? this.tpsPercent,
      coolantTempC: coolantTempC ?? this.coolantTempC,
      intakeTempC: intakeTempC ?? this.intakeTempC,
      lambda: lambda ?? this.lambda,
      batteryVoltage: batteryVoltage ?? this.batteryVoltage,
      injectionMs: injectionMs ?? this.injectionMs,
      ignitionAdvanceDeg: ignitionAdvanceDeg ?? this.ignitionAdvanceDeg,
    );
  }

  static EngineTelemetry initial() {
    return EngineTelemetry(
      timestamp: DateTime.now(),
      rpm: 900,
      mapKpa: 33,
      tpsPercent: 7,
      coolantTempC: 76,
      intakeTempC: 29,
      lambda: 1.0,
      batteryVoltage: 13.8,
      injectionMs: 2.8,
      ignitionAdvanceDeg: 12,
    );
  }
}

