import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../dashboard/domain/providers/dashboard_providers.dart';
import '../../domain/providers/maps_providers.dart';
import '../widgets/map_workbench_card.dart';

class MapsPage extends ConsumerWidget {
  const MapsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final maps = ref.watch(mapsProvider);
    final telemetry = ref.watch(currentTelemetryProvider);

    return ListView(
      children: [
        MapWorkbenchCard(
          map: maps.injectionMap,
          currentRpm: telemetry.rpm,
          currentMap: telemetry.mapKpa,
          onMapChanged: (next) {
            ref.read(mapsProvider.notifier).updateInjectionMap(next);
          },
        ),
        const SizedBox(height: 14),
        MapWorkbenchCard(
          map: maps.ignitionMap,
          currentRpm: telemetry.rpm,
          currentMap: telemetry.mapKpa,
          onMapChanged: (next) {
            ref.read(mapsProvider.notifier).updateIgnitionMap(next);
          },
        ),
        const SizedBox(height: 14),
        MapWorkbenchCard(
          map: maps.afrMap,
          currentRpm: telemetry.rpm,
          currentMap: telemetry.mapKpa,
          onMapChanged: (next) {
            ref.read(mapsProvider.notifier).updateAfrMap(next);
          },
        ),
        const SizedBox(height: 14),
        MapWorkbenchCard(
          map: maps.turboPwmMap,
          currentRpm: telemetry.rpm,
          currentMap: telemetry.mapKpa,
          onMapChanged: (next) {
            ref.read(mapsProvider.notifier).updateTurboPwmMap(next);
          },
        ),
      ],
    );
  }
}
