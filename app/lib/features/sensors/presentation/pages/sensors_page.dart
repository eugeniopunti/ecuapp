import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/sensor_health.dart';
import '../../domain/providers/sensors_providers.dart';

class SensorsPage extends ConsumerWidget {
  const SensorsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final readings = ref.watch(sensorReadingsProvider);

    return ListView.separated(
      itemCount: readings.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final sensor = readings[index];
        final color = switch (sensor.health) {
          SensorHealth.ok => Colors.greenAccent,
          SensorHealth.warning => Colors.amberAccent,
          SensorHealth.error => Theme.of(context).colorScheme.error,
        };

        return Card(
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            title: Text(sensor.name),
            subtitle: Text('Actualizado: ${_time(sensor.timestamp)}'),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${sensor.value.toStringAsFixed(2)} ${sensor.unit}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  sensor.health.name.toUpperCase(),
                  style: TextStyle(color: color),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _time(DateTime timestamp) {
    final hour = timestamp.hour.toString().padLeft(2, '0');
    final minute = timestamp.minute.toString().padLeft(2, '0');
    final second = timestamp.second.toString().padLeft(2, '0');
    return '$hour:$minute:$second';
  }
}

