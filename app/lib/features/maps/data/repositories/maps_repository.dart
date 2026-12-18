import 'dart:math' as math;

import '../../../../core/models/calibration_map.dart';

class MapsRepository {
  MapsRepository()
      : injectionMap = _buildInjectionMap(),
        ignitionMap = _buildIgnitionMap(),
        afrMap = _buildAfrMap(),
        turboPwmMap = _buildTurboPwmMap();

  static const List<double> _standardRpmAxis = [
    0,
    500,
    1000,
    1500,
    2000,
    2500,
    3000,
    3500,
    4000,
    4500,
    5000,
    5500,
    6000,
    6500,
    7000,
    7500,
  ];

  static const List<double> _standardMapAxis = [
    0,
    8,
    24,
    40,
    56,
    72,
    88,
    104,
    120,
    136,
    152,
    168,
    184,
    200,
    216,
    232,
  ];

  CalibrationMap injectionMap;
  CalibrationMap ignitionMap;
  CalibrationMap afrMap;
  CalibrationMap turboPwmMap;

  static CalibrationMap _buildInjectionMap() {
    return CalibrationMap(
      name: 'Mapa VE / Inyeccion',
      rowAxisLabel: 'MAP',
      rowAxisUnit: 'kPa',
      columnAxisLabel: 'RPM',
      columnAxisUnit: 'rpm',
      rowHeaders: _standardMapAxis,
      columnHeaders: _standardRpmAxis,
      values: _generateGrid((row, col) {
        final load = row / 15;
        final rpm = col / 15;
        final base = 5.0 + load * 68.0 + rpm * 10.0 + load * rpm * 12.0;
        final highRpmTrim = math.max(0.0, rpm - 0.82) * 10.0;
        return (base - highRpmTrim).clamp(5.0, 96.0).toDouble();
      }),
    );
  }

  static CalibrationMap _buildIgnitionMap() {
    return CalibrationMap(
      name: 'Mapa de Encendido (SP)',
      rowAxisLabel: 'MAP',
      rowAxisUnit: 'kPa',
      columnAxisLabel: 'RPM',
      columnAxisUnit: 'rpm',
      rowHeaders: _standardMapAxis,
      columnHeaders: _standardRpmAxis,
      values: _generateGrid((row, col) {
        final load = row / 15;
        final rpm = col / 15;
        final advance = 10.0 + rpm * 22.0 - load * 11.0 + math.sin(rpm * math.pi) * 4.0;
        return advance.clamp(7.0, 36.0).toDouble();
      }),
    );
  }

  static CalibrationMap _buildAfrMap() {
    return CalibrationMap(
      name: 'Mapa AFR',
      rowAxisLabel: 'MAP',
      rowAxisUnit: 'kPa',
      columnAxisLabel: 'RPM',
      columnAxisUnit: 'rpm',
      rowHeaders: _standardMapAxis,
      columnHeaders: _standardRpmAxis,
      values: _generateGrid((row, col) {
        final load = row / 15;
        final rpm = col / 15;
        final target = 14.9 - load * 2.5 - math.max(0.0, rpm - 0.6) * 0.35 + (1 - load) * 0.15;
        return target.clamp(11.9, 15.1).toDouble();
      }),
    );
  }

  static CalibrationMap _buildTurboPwmMap() {
    return CalibrationMap(
      name: 'Mapa PWM Turbo (%)',
      rowAxisLabel: 'MAP',
      rowAxisUnit: 'kPa',
      columnAxisLabel: 'RPM',
      columnAxisUnit: 'rpm',
      rowHeaders: _standardMapAxis,
      columnHeaders: _standardRpmAxis,
      values: _generateGrid((row, col) {
        final load = row / 15;
        final rpm = col / 15;
        final pwm = math.max(0.0, (load - 0.35) * 90.0 + (rpm - 0.3) * 26.0);
        return pwm.clamp(0.0, 95.0).toDouble();
      }),
    );
  }

  static List<List<double>> _generateGrid(double Function(int row, int col) compute) {
    return List.generate(
      _standardMapAxis.length,
      (row) => List.generate(
        _standardRpmAxis.length,
        (col) => double.parse(compute(row, col).toStringAsFixed(1)),
      ),
    );
  }
}
