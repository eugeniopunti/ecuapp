import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/connection_models.dart';
import '../../../connection/domain/providers/connection_providers.dart';
import '../../../datalogger/domain/providers/datalog_providers.dart';
import '../../../profiles/domain/providers/profiles_providers.dart';
import '../../domain/providers/dashboard_gauge_providers.dart';
import '../../domain/providers/dashboard_metric_config.dart';
import '../../domain/providers/dashboard_providers.dart';
import '../widgets/competition_dashboard.dart';
import '../widgets/dashboard_range_editor.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final telemetry = ref.watch(currentTelemetryProvider);
    final ranges = ref.watch(dashboardGaugeRangesProvider);
    final connection = ref.watch(connectionInfoStreamProvider).maybeWhen(
          data: (value) => value,
          orElse: () => EcuConnectionInfo.disconnected,
        );
    final snapshot = ref.watch(ecuDeviceSnapshotProvider).valueOrNull;
    final isRecording =
        ref.watch(datalogProvider.select((state) => state.isRecording));
    final profiles = ref.watch(profilesProvider);
    final ecuSettings = profiles.ecuActiveProfile?.controlSettings;
    final localSettings = profiles.activeProfile?.controlSettings;
    final settings = ecuSettings ?? localSettings;

    return CompetitionDashboard(
      telemetry: telemetry,
      ranges: ranges,
      connection: connection,
      isSyncing: snapshot?.isSyncing ?? false,
      isRecording: isRecording,
      rpmLimit: (settings?.rpmLimit ?? 7000).toDouble(),
      idleRpm: settings?.idleRpm ?? 900,
      profileName: profiles.activeProfile?.name ??
          profiles.ecuActiveProfile?.name ??
          'Sin perfil',
      reserveMenuSpace: MediaQuery.sizeOf(context).width < 720,
      onEditRanges: () => _openRangeEditor(context, ref, ranges),
    );
  }

  Future<void> _openRangeEditor(
    BuildContext context,
    WidgetRef ref,
    Map<String, GaugeRange> ranges,
  ) async {
    final configs = dashboardMetricConfigs
        .where((config) => config.id != 'battery')
        .toList(growable: false);
    final width = MediaQuery.sizeOf(context).width;
    Map<String, GaugeRange>? result;

    if (width < 700) {
      result = await showModalBottomSheet<Map<String, GaugeRange>>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Theme.of(context).colorScheme.surface,
        builder: (context) => FractionallySizedBox(
          heightFactor: 0.9,
          child: DashboardRangeEditor(
            configs: configs,
            ranges: ranges,
            onSave: (value) => Navigator.of(context).pop(value),
          ),
        ),
      );
    } else {
      result = await showDialog<Map<String, GaugeRange>>(
        context: context,
        builder: (context) => Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 780,
              maxHeight: 700,
            ),
            child: DashboardRangeEditor(
              configs: configs,
              ranges: ranges,
              onSave: (value) => Navigator.of(context).pop(value),
            ),
          ),
        ),
      );
    }

    if (result != null) {
      await ref
          .read(dashboardGaugeRangesProvider.notifier)
          .updateRanges(result);
    }
  }
}
