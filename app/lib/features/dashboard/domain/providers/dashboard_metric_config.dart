import 'package:flutter/material.dart';

class GaugeRange {
  const GaugeRange({required this.min, required this.max});

  final double min;
  final double max;

  GaugeRange copyWith({double? min, double? max}) {
    return GaugeRange(min: min ?? this.min, max: max ?? this.max);
  }
}

enum GaugeType { bar, semi }

enum GaugeBehavior { higherWorse, lowerWorse, centerBest, neutral }

class GaugePolicy {
  const GaugePolicy({
    required this.behavior,
    this.center = 0.5,
    this.goodBandHalfWidth = 0.2,
  });

  final GaugeBehavior behavior;
  final double center;
  final double goodBandHalfWidth;

  List<double> get stops {
    switch (behavior) {
      case GaugeBehavior.higherWorse:
        return const [0.0, 0.5, 0.8, 1.0];
      case GaugeBehavior.lowerWorse:
        return const [0.0, 0.2, 0.5, 1.0];
      case GaugeBehavior.centerBest:
        return const [0.0, 0.2, 0.5, 0.8, 1.0];
      case GaugeBehavior.neutral:
        return const [0.0, 1.0];
    }
  }

  List<Color> get colors {
    switch (behavior) {
      case GaugeBehavior.higherWorse:
        return const [
          Color(0xFF2ECC71),
          Color(0xFFF1C40F),
          Color(0xFFF39C12),
          Color(0xFFE74C3C),
        ];
      case GaugeBehavior.lowerWorse:
        return const [
          Color(0xFFE74C3C),
          Color(0xFFF39C12),
          Color(0xFFF1C40F),
          Color(0xFF2ECC71),
        ];
      case GaugeBehavior.centerBest:
        return const [
          Color(0xFFE74C3C),
          Color(0xFFF39C12),
          Color(0xFF2ECC71),
          Color(0xFFF1C40F),
          Color(0xFFE74C3C),
        ];
      case GaugeBehavior.neutral:
        return const [
          Color(0xFF36D489),
          Color(0xFF36D489),
        ];
    }
  }

  bool isAlarm(double normalized) {
    final t = normalized.clamp(0.0, 1.0);
    switch (behavior) {
      case GaugeBehavior.higherWorse:
        return t >= 0.8;
      case GaugeBehavior.lowerWorse:
        return t <= 0.2;
      case GaugeBehavior.centerBest:
        final distance = (t - center).abs();
        return distance > (goodBandHalfWidth + 0.18);
      case GaugeBehavior.neutral:
        return false;
    }
  }
}

class DashboardMetricConfig {
  const DashboardMetricConfig({
    required this.id,
    required this.label,
    required this.unit,
    required this.gaugeType,
    required this.defaultRange,
    required this.policy,
  });

  final String id;
  final String label;
  final String unit;
  final GaugeType gaugeType;
  final GaugeRange defaultRange;
  final GaugePolicy policy;
}
