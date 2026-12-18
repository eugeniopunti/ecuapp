import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/protocol/ecu_commands.dart';
import '../../domain/models/datalog_models.dart';
import '../../domain/providers/datalog_providers.dart';

class LogsPage extends ConsumerStatefulWidget {
  const LogsPage({super.key});

  @override
  ConsumerState<LogsPage> createState() => _LogsPageState();
}

class _LogsPageState extends ConsumerState<LogsPage> {
  int _command = EcuCommands.rpm;
  int? _sessionId;
  bool _paused = false;
  List<DatalogPoint> _frozen = const [];

  static const _variables = <int, String>{
    EcuCommands.rpm: 'RPM',
    EcuCommands.map: 'MAP',
    EcuCommands.tps: 'TPS',
    EcuCommands.engineTemp: 'Temp. motor',
    EcuCommands.mat: 'MAT',
    EcuCommands.afrMeasured: 'AFR',
    EcuCommands.ignitionAdvance: 'Avance',
    EcuCommands.injectionPulse: 'Inyeccion',
  };

  @override
  Widget build(BuildContext context) {
    final datalog = ref.watch(datalogProvider);
    _ensureSession(datalog);
    final currentId = datalog.currentSession?.id;
    final isCurrent = _sessionId != null && _sessionId == currentId;

    final livePoints = datalog.recentPoints
        .where((point) => point.command == _command)
        .toList();
    final historical = !isCurrent && _sessionId != null
        ? ref.watch(
            datalogSessionPointsProvider(
              (sessionId: _sessionId!, command: _command),
            ),
          )
        : null;
    final points = _paused
        ? _frozen
        : isCurrent
            ? livePoints
            : historical?.valueOrNull ?? const <DatalogPoint>[];

    return Column(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 280,
                  child: DropdownButtonFormField<int>(
                    value: _sessionId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Sesion',
                      prefixIcon: Icon(Icons.history_rounded),
                    ),
                    items: datalog.sessions
                        .map(
                          (session) => DropdownMenuItem(
                            value: session.id,
                            child: Text(
                              '${_date(session.startedAt)} - ${session.deviceName}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setState(() {
                      _sessionId = value;
                      _paused = false;
                    }),
                  ),
                ),
                SizedBox(
                  width: 210,
                  child: DropdownButtonFormField<int>(
                    value: _command,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Variable',
                      prefixIcon: Icon(Icons.multiline_chart_rounded),
                    ),
                    items: _variables.entries
                        .map(
                          (entry) => DropdownMenuItem(
                            value: entry.key,
                            child: Text(entry.value),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setState(() {
                      _command = value ?? EcuCommands.rpm;
                      _paused = false;
                    }),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: isCurrent
                      ? () => setState(() {
                            if (_paused) {
                              _paused = false;
                            } else {
                              _frozen = List<DatalogPoint>.from(livePoints);
                              _paused = true;
                            }
                          })
                      : null,
                  icon: Icon(
                    _paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                  ),
                  label: Text(_paused ? 'Reanudar' : 'Pausar vista'),
                ),
                FilledButton.icon(
                  onPressed: _sessionId == null ? null : _export,
                  icon: const Icon(Icons.ios_share_rounded),
                  label: const Text('Exportar CSV'),
                ),
                Chip(
                  avatar: Icon(
                    Icons.circle,
                    size: 12,
                    color: datalog.isRecording ? Colors.redAccent : Colors.grey,
                  ),
                  label: Text(
                    datalog.isRecording ? 'Grabando' : 'Sin grabacion activa',
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 22, 12),
              child: points.isEmpty
                  ? const Center(
                      child: Text('No hay muestras para esta seleccion.'),
                    )
                  : _TelemetryChart(
                      points: points,
                      label: _variables[_command] ?? 'Valor',
                    ),
            ),
          ),
        ),
      ],
    );
  }

  void _ensureSession(DatalogState state) {
    if (_sessionId != null || state.sessions.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _sessionId == null) {
        setState(() => _sessionId = state.sessions.first.id);
      }
    });
  }

  Future<void> _export() async {
    final file =
        await ref.read(datalogRepositoryProvider).exportCsv(_sessionId!);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        subject: 'Datalog ECUlera - sesion $_sessionId',
      ),
    );
  }

  String _date(DateTime value) {
    String p(int n) => n.toString().padLeft(2, '0');
    return '${p(value.day)}/${p(value.month)} ${p(value.hour)}:${p(value.minute)}';
  }
}

class _TelemetryChart extends StatelessWidget {
  const _TelemetryChart({required this.points, required this.label});

  final List<DatalogPoint> points;
  final String label;

  @override
  Widget build(BuildContext context) {
    final visible =
        points.length > 1200 ? points.sublist(points.length - 1200) : points;
    final start = visible.first.timestamp.microsecondsSinceEpoch;
    final spots = visible
        .map(
          (point) => FlSpot(
            (point.timestamp.microsecondsSinceEpoch - start) / 1000000.0,
            point.engineeringValue,
          ),
        )
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label, style: Theme.of(context).textTheme.titleLarge),
            const Spacer(),
            Text('${spots.length} muestras visibles'),
          ],
        ),
        const SizedBox(height: 14),
        Expanded(
          child: LineChart(
            LineChartData(
              minX: spots.first.x,
              maxX: spots.last.x == spots.first.x
                  ? spots.first.x + 1
                  : spots.last.x,
              gridData: FlGridData(
                drawVerticalLine: true,
                getDrawingHorizontalLine: (_) => FlLine(
                  color: Colors.white.withOpacity(0.08),
                  strokeWidth: 1,
                ),
                getDrawingVerticalLine: (_) => FlLine(
                  color: Colors.white.withOpacity(0.05),
                  strokeWidth: 1,
                ),
              ),
              borderData: FlBorderData(
                show: true,
                border: Border.all(color: Colors.white12),
              ),
              titlesData: const FlTitlesData(
                topTitles: AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                bottomTitles: AxisTitles(
                  axisNameWidget: Text('Tiempo [s]'),
                  sideTitles: SideTitles(showTitles: true, reservedSize: 30),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(showTitles: true, reservedSize: 48),
                ),
              ),
              lineTouchData: const LineTouchData(enabled: true),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  curveSmoothness: 0.2,
                  color: const Color(0xFF33E1E8),
                  barWidth: 2.4,
                  dotData: const FlDotData(show: false),
                  belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0xFF33E1E8).withOpacity(0.24),
                        const Color(0xFF33E1E8).withOpacity(0.01),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            duration: const Duration(milliseconds: 180),
          ),
        ),
      ],
    );
  }
}
