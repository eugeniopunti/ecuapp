import 'calibration_map.dart';

class EcuDeviceSnapshot {
  const EcuDeviceSnapshot({
    required this.realtimeValues,
    required this.sensorCalibrationValues,
    required this.parameterValues,
    required this.injectionMap,
    required this.ignitionMap,
    required this.afrMap,
    required this.turboPwmMap,
    required this.isSyncing,
    required this.lastSyncAt,
  });

  final Map<int, int> realtimeValues;
  final Map<int, int> sensorCalibrationValues;
  final Map<int, int> parameterValues;
  final CalibrationMap? injectionMap;
  final CalibrationMap? ignitionMap;
  final CalibrationMap? afrMap;
  final CalibrationMap? turboPwmMap;
  final bool isSyncing;
  final DateTime? lastSyncAt;

  bool get hasDeviceConfiguration {
    return parameterValues.isNotEmpty ||
        sensorCalibrationValues.isNotEmpty ||
        injectionMap != null ||
        ignitionMap != null ||
        afrMap != null ||
        turboPwmMap != null;
  }

  EcuDeviceSnapshot copyWith({
    Map<int, int>? realtimeValues,
    Map<int, int>? sensorCalibrationValues,
    Map<int, int>? parameterValues,
    CalibrationMap? injectionMap,
    CalibrationMap? ignitionMap,
    CalibrationMap? afrMap,
    CalibrationMap? turboPwmMap,
    bool clearInjectionMap = false,
    bool clearIgnitionMap = false,
    bool clearAfrMap = false,
    bool clearTurboPwmMap = false,
    bool? isSyncing,
    DateTime? lastSyncAt,
    bool clearLastSyncAt = false,
  }) {
    return EcuDeviceSnapshot(
      realtimeValues: realtimeValues ?? this.realtimeValues,
      sensorCalibrationValues:
          sensorCalibrationValues ?? this.sensorCalibrationValues,
      parameterValues: parameterValues ?? this.parameterValues,
      injectionMap: clearInjectionMap ? null : (injectionMap ?? this.injectionMap),
      ignitionMap: clearIgnitionMap ? null : (ignitionMap ?? this.ignitionMap),
      afrMap: clearAfrMap ? null : (afrMap ?? this.afrMap),
      turboPwmMap: clearTurboPwmMap ? null : (turboPwmMap ?? this.turboPwmMap),
      isSyncing: isSyncing ?? this.isSyncing,
      lastSyncAt: clearLastSyncAt ? null : (lastSyncAt ?? this.lastSyncAt),
    );
  }

  static const empty = EcuDeviceSnapshot(
    realtimeValues: {},
    sensorCalibrationValues: {},
    parameterValues: {},
    injectionMap: null,
    ignitionMap: null,
    afrMap: null,
    turboPwmMap: null,
    isSyncing: false,
    lastSyncAt: null,
  );
}
