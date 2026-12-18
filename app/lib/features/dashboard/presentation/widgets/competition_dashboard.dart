import 'package:flutter/material.dart';

import '../../../../core/models/connection_models.dart';
import '../../../../core/models/engine_telemetry.dart';
import '../../domain/providers/dashboard_gauge_providers.dart';
import '../../domain/providers/dashboard_metric_config.dart';

class CompetitionDashboard extends StatelessWidget {
  const CompetitionDashboard({
    super.key,
    required this.telemetry,
    required this.ranges,
    required this.connection,
    required this.isSyncing,
    required this.isRecording,
    required this.rpmLimit,
    required this.idleRpm,
    required this.profileName,
    required this.reserveMenuSpace,
    required this.onEditRanges,
  });

  final EngineTelemetry telemetry;
  final Map<String, GaugeRange> ranges;
  final EcuConnectionInfo connection;
  final bool isSyncing;
  final bool isRecording;
  final double rpmLimit;
  final int idleRpm;
  final String profileName;
  final bool reserveMenuSpace;
  final VoidCallback onEditRanges;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final wide = width >= 700 || width > height * 1.35;
        final dense = height < 520;
        final statusHeight = dense ? 38.0 : 46.0;
        final shiftHeight = dense ? 25.0 : 32.0;
        final footerHeight = dense ? 31.0 : 38.0;

        final map = _reading('map', telemetry.mapKpa);
        final lambda = _reading('lambda', telemetry.lambda);
        final coolant = _reading('coolant', telemetry.coolantTempC);
        final secondary = [
          _reading('tps', telemetry.tpsPercent),
          _reading('iat', telemetry.intakeTempC),
          _reading('adv', telemetry.ignitionAdvanceDeg),
          _reading('inj', telemetry.injectionMs),
        ];

        return DecoratedBox(
          key: const Key('competition-dashboard'),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF151C23),
                Color(0xFF0C1117),
                Color(0xFF10171D),
              ],
              stops: [0, 0.58, 1],
            ),
          ),
          child: Column(
            children: [
              SizedBox(
                height: statusHeight,
                child: _StatusBar(
                  connection: connection,
                  isSyncing: isSyncing,
                  isRecording: isRecording,
                  reserveMenuSpace: reserveMenuSpace,
                  dense: dense,
                ),
              ),
              const _HorizontalRule(),
              SizedBox(
                height: shiftHeight,
                child: _ShiftLightBar(
                  rpm: telemetry.rpm,
                  rpmLimit: rpmLimit,
                  dense: dense,
                ),
              ),
              const _HorizontalRule(),
              Expanded(
                child: wide
                    ? _WideTelemetryLayout(
                        telemetry: telemetry,
                        rpmLimit: rpmLimit,
                        map: map,
                        lambda: lambda,
                        coolant: coolant,
                        secondary: secondary,
                        dense: dense,
                      )
                    : _PortraitTelemetryLayout(
                        telemetry: telemetry,
                        rpmLimit: rpmLimit,
                        map: map,
                        lambda: lambda,
                        coolant: coolant,
                        secondary: secondary,
                        dense: dense,
                      ),
              ),
              const _HorizontalRule(),
              SizedBox(
                height: footerHeight,
                child: _FooterBar(
                  profileName: profileName,
                  idleRpm: idleRpm,
                  timestamp: telemetry.timestamp,
                  dense: dense,
                  onEditRanges: onEditRanges,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  _MetricReading _reading(String id, double value) {
    final config = dashboardMetricConfigs.firstWhere(
      (item) => item.id == id,
    );
    final range = ranges[id] ?? config.defaultRange;
    return _MetricReading(config: config, range: range, value: value);
  }
}

class _WideTelemetryLayout extends StatelessWidget {
  const _WideTelemetryLayout({
    required this.telemetry,
    required this.rpmLimit,
    required this.map,
    required this.lambda,
    required this.coolant,
    required this.secondary,
    required this.dense,
  });

  final EngineTelemetry telemetry;
  final double rpmLimit;
  final _MetricReading map;
  final _MetricReading lambda;
  final _MetricReading coolant;
  final List<_MetricReading> secondary;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          flex: dense ? 5 : 6,
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: _RpmRegion(
                  rpm: telemetry.rpm,
                  rpmLimit: rpmLimit,
                  dense: dense,
                ),
              ),
              const _VerticalRule(),
              Expanded(
                flex: 2,
                child: _CriticalRegion(
                  readings: [map, lambda, coolant],
                  horizontal: dense,
                  dense: dense,
                ),
              ),
            ],
          ),
        ),
        const _HorizontalRule(),
        Expanded(
          flex: dense ? 2 : 3,
          child: _SecondaryRegion(
            readings: secondary,
            horizontal: true,
            dense: dense,
          ),
        ),
      ],
    );
  }
}

class _PortraitTelemetryLayout extends StatelessWidget {
  const _PortraitTelemetryLayout({
    required this.telemetry,
    required this.rpmLimit,
    required this.map,
    required this.lambda,
    required this.coolant,
    required this.secondary,
    required this.dense,
  });

  final EngineTelemetry telemetry;
  final double rpmLimit;
  final _MetricReading map;
  final _MetricReading lambda;
  final _MetricReading coolant;
  final List<_MetricReading> secondary;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          flex: dense ? 4 : 5,
          child: _RpmRegion(
            rpm: telemetry.rpm,
            rpmLimit: rpmLimit,
            dense: dense,
          ),
        ),
        const _HorizontalRule(),
        Expanded(
          flex: 3,
          child: _CriticalRegion(
            readings: [map, lambda, coolant],
            horizontal: true,
            dense: dense,
          ),
        ),
        const _HorizontalRule(),
        Expanded(
          flex: dense ? 4 : 5,
          child: _SecondaryRegion(
            readings: secondary,
            horizontal: false,
            dense: dense,
          ),
        ),
      ],
    );
  }
}

class _StatusBar extends StatelessWidget {
  const _StatusBar({
    required this.connection,
    required this.isSyncing,
    required this.isRecording,
    required this.reserveMenuSpace,
    required this.dense,
  });

  final EcuConnectionInfo connection;
  final bool isSyncing;
  final bool isRecording;
  final bool reserveMenuSpace;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final connected = connection.status == EcuConnectionStatus.connected;
    final type = switch (connection.type) {
      ConnectionType.usb => 'USB',
      ConnectionType.bluetooth => 'BT',
      ConnectionType.mock => 'DEMO',
      null => 'ECU',
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        final showLabels = constraints.maxWidth >= 500;
        return Padding(
          padding: EdgeInsets.fromLTRB(
            reserveMenuSpace ? 60 : 14,
            4,
            12,
            4,
          ),
          child: Row(
            children: [
              Container(
                width: 5,
                height: dense ? 18 : 23,
                color: const Color(0xFF33E1E8),
                transform: Matrix4.skewX(-0.16),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  showLabels ? 'ECULERA // LIVE' : 'ECULERA',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: dense ? 11 : 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              const Spacer(),
              _StatusIndicator(
                key: const Key('connection-indicator'),
                icon: connected ? Icons.link_rounded : Icons.link_off_rounded,
                label: connected ? '$type CONECTADA' : 'DESCONECTADA',
                showLabel: showLabels,
                color: connected ? const Color(0xFF35E78D) : Colors.white38,
              ),
              const SizedBox(width: 8),
              _StatusIndicator(
                icon: isSyncing ? Icons.sync_rounded : Icons.verified_rounded,
                label: isSyncing ? 'SYNC' : 'OK',
                showLabel: showLabels,
                color: isSyncing
                    ? const Color(0xFFFFC928)
                    : const Color(0xFF33E1E8),
              ),
              const SizedBox(width: 8),
              _StatusIndicator(
                key: const Key('datalog-indicator'),
                icon: Icons.fiber_manual_record_rounded,
                label: isRecording ? 'REC' : 'LOG',
                showLabel: showLabels,
                color: isRecording ? const Color(0xFFFF365C) : Colors.white38,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StatusIndicator extends StatelessWidget {
  const _StatusIndicator({
    super.key,
    required this.icon,
    required this.label,
    required this.showLabel,
    required this.color,
  });

  final IconData icon;
  final String label;
  final bool showLabel;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          if (showLabel) ...[
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.7,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ShiftLightBar extends StatelessWidget {
  const _ShiftLightBar({
    required this.rpm,
    required this.rpmLimit,
    required this.dense,
  });

  final double rpm;
  final double rpmLimit;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final progress = rpmLimit <= 0 ? 0.0 : (rpm / rpmLimit).clamp(0.0, 1.0);
    final activeCount = (progress * 10).ceil().clamp(0, 10);
    return Semantics(
      label: 'Shift-light $activeCount de 10',
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: dense ? 10 : 14,
          vertical: dense ? 6 : 8,
        ),
        child: Row(
          children: List.generate(10, (index) {
            final active = index < activeCount;
            final color = index < 5
                ? const Color(0xFF35E78D)
                : index < 8
                    ? const Color(0xFFFFC928)
                    : const Color(0xFFFF365C);
            return Expanded(
              child: Container(
                key: Key('shift-light-$index'),
                height: double.infinity,
                margin: EdgeInsets.only(right: index == 9 ? 0 : 4),
                transform: Matrix4.skewX(-0.16),
                decoration: BoxDecoration(
                  color: active ? color : color.withValues(alpha: 0.13),
                  boxShadow: active
                      ? [
                          BoxShadow(
                            color: color.withValues(alpha: 0.5),
                            blurRadius: 6,
                          ),
                        ]
                      : null,
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _RpmRegion extends StatelessWidget {
  const _RpmRegion({
    required this.rpm,
    required this.rpmLimit,
    required this.dense,
  });

  final double rpm;
  final double rpmLimit;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final progress = rpmLimit <= 0 ? 0.0 : (rpm / rpmLimit).clamp(0.0, 1.0);
    final valueColor = progress >= 0.9
        ? const Color(0xFFFF365C)
        : progress >= 0.72
            ? const Color(0xFFFFC928)
            : const Color(0xFFE7EDF2);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        dense ? 12 : 18,
        dense ? 8 : 12,
        dense ? 12 : 18,
        dense ? 7 : 10,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'REGIMEN DEL MOTOR',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white60,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
              Text(
                'CORTE ${rpmLimit.toStringAsFixed(0)}',
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      rpm.toStringAsFixed(0),
                      key: const Key('rpm-value'),
                      style: TextStyle(
                        color: valueColor,
                        fontSize: dense ? 54 : 82,
                        height: 0.9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -2,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Padding(
                      padding: EdgeInsets.only(bottom: dense ? 4 : 7),
                      child: const Text(
                        'RPM',
                        style: TextStyle(
                          color: Colors.white60,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          _RpmTrack(progress: progress),
          const SizedBox(height: 3),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('0', style: _scaleStyle),
              Text(
                (rpmLimit / 2).toStringAsFixed(0),
                style: _scaleStyle,
              ),
              Text(rpmLimit.toStringAsFixed(0), style: _scaleStyle),
            ],
          ),
        ],
      ),
    );
  }
}

class _RpmTrack extends StatelessWidget {
  const _RpmTrack({required this.progress});

  final double progress;

  static const _gradient = LinearGradient(
    colors: [
      Color(0xFF33E1E8),
      Color(0xFF35E78D),
      Color(0xFFFFC928),
      Color(0xFFFF365C),
    ],
    stops: [0, 0.55, 0.78, 1],
  );

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 9,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final marker = (constraints.maxWidth * progress)
              .clamp(3.0, constraints.maxWidth - 3.0);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _gradient.colors
                          .map((color) => color.withValues(alpha: 0.2))
                          .toList(),
                      stops: _gradient.stops,
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: ClipRect(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    widthFactor: progress,
                    child: const SizedBox.expand(
                      child: DecoratedBox(
                        decoration: BoxDecoration(gradient: _gradient),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: marker - 2.5,
                top: 2,
                child: Container(
                  width: 5,
                  height: 5,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CriticalRegion extends StatelessWidget {
  const _CriticalRegion({
    required this.readings,
    required this.horizontal,
    required this.dense,
  });

  final List<_MetricReading> readings;
  final bool horizontal;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    if (horizontal) {
      return Row(
        children: [
          for (int index = 0; index < readings.length; index++) ...[
            Expanded(
              child: _MetricRegion(
                reading: readings[index],
                critical: true,
                dense: dense,
              ),
            ),
            if (index != readings.length - 1) const _VerticalRule(),
          ],
        ],
      );
    }

    return Column(
      children: [
        for (int index = 0; index < readings.length; index++) ...[
          Expanded(
            child: _MetricRegion(
              reading: readings[index],
              critical: true,
              dense: dense,
            ),
          ),
          if (index != readings.length - 1) const _HorizontalRule(),
        ],
      ],
    );
  }
}

class _SecondaryRegion extends StatelessWidget {
  const _SecondaryRegion({
    required this.readings,
    required this.horizontal,
    required this.dense,
  });

  final List<_MetricReading> readings;
  final bool horizontal;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    if (horizontal) {
      return Row(
        children: [
          for (int index = 0; index < readings.length; index++) ...[
            Expanded(
              child: _MetricRegion(
                reading: readings[index],
                critical: false,
                dense: dense,
              ),
            ),
            if (index != readings.length - 1) const _VerticalRule(),
          ],
        ],
      );
    }

    return Column(
      children: [
        Expanded(
          child: Row(
            children: [
              Expanded(
                child: _MetricRegion(
                  reading: readings[0],
                  critical: false,
                  dense: dense,
                ),
              ),
              const _VerticalRule(),
              Expanded(
                child: _MetricRegion(
                  reading: readings[1],
                  critical: false,
                  dense: dense,
                ),
              ),
            ],
          ),
        ),
        const _HorizontalRule(),
        Expanded(
          child: Row(
            children: [
              Expanded(
                child: _MetricRegion(
                  reading: readings[2],
                  critical: false,
                  dense: dense,
                ),
              ),
              const _VerticalRule(),
              Expanded(
                child: _MetricRegion(
                  reading: readings[3],
                  critical: false,
                  dense: dense,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MetricRegion extends StatelessWidget {
  const _MetricRegion({
    required this.reading,
    required this.critical,
    required this.dense,
  });

  final _MetricReading reading;
  final bool critical;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final color = reading.color;
    return Semantics(
      label:
          '${reading.config.label}: ${reading.valueText} ${reading.config.unit}',
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: dense ? 8 : 13,
          vertical: dense ? 5 : 9,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    reading.config.label.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white60,
                      fontSize: dense ? 9 : 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                if (reading.isAlarm)
                  Icon(
                    Icons.warning_amber_rounded,
                    key: Key('metric-${reading.config.id}-alarm'),
                    size: dense ? 13 : 15,
                    color: const Color(0xFFFF365C),
                  ),
              ],
            ),
            SizedBox(height: dense ? 2 : 5),
            Flexible(
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: RichText(
                    key: Key('metric-${reading.config.id}-value'),
                    text: TextSpan(
                      style: TextStyle(
                        color:
                            reading.isAlarm ? const Color(0xFFFF6A82) : color,
                        fontSize:
                            critical ? (dense ? 25 : 34) : (dense ? 21 : 29),
                        height: 1,
                        fontWeight: FontWeight.w900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                      children: [
                        TextSpan(text: reading.valueText),
                        TextSpan(
                          text: ' ${reading.config.unit}',
                          style: TextStyle(
                            color: Colors.white54,
                            fontSize:
                                critical ? (dense ? 10 : 13) : (dense ? 9 : 11),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(height: dense ? 3 : 7),
            _MetricTrack(reading: reading),
          ],
        ),
      ),
    );
  }
}

class _MetricTrack extends StatelessWidget {
  const _MetricTrack({required this.reading});

  final _MetricReading reading;

  @override
  Widget build(BuildContext context) {
    final colors = reading.config.policy.colors;
    final stops = reading.config.policy.stops;
    final progress = reading.normalized;
    return SizedBox(
      height: 6,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final marker = (constraints.maxWidth * progress)
              .clamp(2.5, constraints.maxWidth - 2.5);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: colors
                          .map((color) => color.withValues(alpha: 0.26))
                          .toList(),
                      stops: stops,
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: ClipRect(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    widthFactor: progress,
                    child: SizedBox.expand(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: colors,
                            stops: stops,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: marker - 2,
                top: 1,
                child: Container(
                  width: 4,
                  height: 4,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FooterBar extends StatelessWidget {
  const _FooterBar({
    required this.profileName,
    required this.idleRpm,
    required this.timestamp,
    required this.dense,
    required this.onEditRanges,
  });

  final String profileName;
  final int idleRpm;
  final DateTime timestamp;
  final bool dense;
  final VoidCallback onEditRanges;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final showTimestamp = constraints.maxWidth >= 520;
        return Padding(
          padding: EdgeInsets.only(left: dense ? 10 : 14),
          child: Row(
            children: [
              Text(
                'RALENTI ',
                style: TextStyle(
                  color: Colors.white38,
                  fontSize: dense ? 9 : 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '$idleRpm RPM',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: dense ? 9 : 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 14),
              const Text(
                'PERFIL ',
                style: TextStyle(
                  color: Colors.white38,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Expanded(
                child: Text(
                  profileName.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: const Color(0xFF33E1E8),
                    fontSize: dense ? 9 : 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (showTimestamp)
                Text(
                  'MUESTRA ${_time(timestamp)}',
                  style: const TextStyle(
                    color: Colors.white38,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              IconButton(
                key: const Key('range-settings-button'),
                tooltip: 'Editar rangos',
                onPressed: onEditRanges,
                icon: const Icon(Icons.tune_rounded, size: 18),
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: BoxConstraints.tightFor(
                  width: dense ? 34 : 38,
                  height: dense ? 30 : 36,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _time(DateTime value) {
    String p(int n) => n.toString().padLeft(2, '0');
    return '${p(value.hour)}:${p(value.minute)}:${p(value.second)}';
  }
}

class _MetricReading {
  const _MetricReading({
    required this.config,
    required this.range,
    required this.value,
  });

  final DashboardMetricConfig config;
  final GaugeRange range;
  final double value;

  double get normalized {
    if (range.max <= range.min) return 0;
    return ((value - range.min) / (range.max - range.min)).clamp(0.0, 1.0);
  }

  bool get isAlarm {
    return value < range.min ||
        value > range.max ||
        config.policy.isAlarm(normalized);
  }

  Color get color => _colorAt(
        normalized,
        config.policy.stops,
        config.policy.colors,
      );

  String get valueText {
    if (config.id == 'lambda' || config.id == 'inj') {
      return value.toStringAsFixed(2);
    }
    if (config.id == 'map' || config.id == 'tps' || config.id == 'adv') {
      return value.toStringAsFixed(1);
    }
    return value.toStringAsFixed(0);
  }
}

Color _colorAt(double value, List<double> stops, List<Color> colors) {
  final count = stops.length < colors.length ? stops.length : colors.length;
  if (count == 0) return const Color(0xFF35E78D);
  if (count == 1 || value <= stops.first) return colors.first;
  if (value >= stops[count - 1]) return colors[count - 1];

  for (int index = 0; index < count - 1; index++) {
    final start = stops[index];
    final end = stops[index + 1];
    if (value >= start && value <= end) {
      final local = end == start ? 0.0 : (value - start) / (end - start);
      return Color.lerp(colors[index], colors[index + 1], local) ??
          colors[index];
    }
  }
  return colors[count - 1];
}

class _HorizontalRule extends StatelessWidget {
  const _HorizontalRule();

  @override
  Widget build(BuildContext context) {
    return Container(height: 1, color: Colors.white10);
  }
}

class _VerticalRule extends StatelessWidget {
  const _VerticalRule();

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, color: Colors.white10);
  }
}

const _scaleStyle = TextStyle(
  color: Colors.white38,
  fontSize: 9,
  fontWeight: FontWeight.w700,
);
