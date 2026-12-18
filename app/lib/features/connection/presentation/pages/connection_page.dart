import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/connection_models.dart';
import '../../../../core/models/ecu_device_snapshot.dart';
import '../../domain/providers/connection_providers.dart';

class ConnectionPage extends ConsumerStatefulWidget {
  const ConnectionPage({super.key});

  @override
  ConsumerState<ConnectionPage> createState() => _ConnectionPageState();
}

class _ConnectionPageState extends ConsumerState<ConnectionPage> {
  ConnectionType _type = ConnectionType.usb;
  EcuConnectionDevice? _selected;
  int _baudRate = 115200;
  bool _discovering = false;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final info = ref.watch(connectionInfoStreamProvider).maybeWhen(
          data: (value) => value,
          orElse: () => EcuConnectionInfo.disconnected,
        );
    final devices = ref.watch(discoveredDevicesProvider);
    final snapshot = ref.watch(ecuDeviceSnapshotProvider).maybeWhen(
          data: (value) => value,
          orElse: () => null,
        );
    final connected = info.status == EcuConnectionStatus.connected;
    final busy = info.status == EcuConnectionStatus.connecting || _discovering;

    return ListView(
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Conexion ECU',
                      style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 4),
                  const Text(
                    'USB OTG y Bluetooth clasico SPP comparten el mismo protocolo.',
                  ),
                  const SizedBox(height: 18),
                  SegmentedButton<ConnectionType>(
                    segments: const [
                      ButtonSegment(
                        value: ConnectionType.usb,
                        icon: Icon(Icons.usb_rounded),
                        label: Text('USB'),
                      ),
                      ButtonSegment(
                        value: ConnectionType.bluetooth,
                        icon: Icon(Icons.bluetooth_rounded),
                        label: Text('BT SPP'),
                      ),
                      ButtonSegment(
                        value: ConnectionType.mock,
                        icon: Icon(Icons.memory_rounded),
                        label: Text('Demo'),
                      ),
                    ],
                    selected: {_type},
                    onSelectionChanged: connected || busy
                        ? null
                        : (selection) {
                            setState(() {
                              _type = selection.first;
                              _selected = null;
                              _error = null;
                            });
                            ref.read(discoveredDevicesProvider.notifier).state =
                                const [];
                          },
                  ),
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final stacked = constraints.maxWidth < 620;
                      final selector = DropdownButtonFormField<String>(
                        value: devices.any((d) => d.id == _selected?.id)
                            ? _selected!.id
                            : null,
                        decoration: InputDecoration(
                          labelText: _type == ConnectionType.bluetooth
                              ? 'Dispositivo Bluetooth'
                              : _type == ConnectionType.usb
                                  ? 'Dispositivo USB'
                                  : 'Dispositivo simulado',
                          prefixIcon: const Icon(Icons.cable_rounded),
                        ),
                        items: devices
                            .map(
                              (device) => DropdownMenuItem(
                                value: device.id,
                                child: Text(
                                  device.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: connected || busy
                            ? null
                            : (id) {
                                setState(() {
                                  _selected =
                                      devices.firstWhere((d) => d.id == id);
                                });
                              },
                      );
                      final scan = OutlinedButton.icon(
                        onPressed: connected || busy ? null : _discover,
                        icon: _discovering
                            ? const SizedBox.square(
                                dimension: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.search_rounded),
                        label: Text(
                          _type == ConnectionType.bluetooth
                              ? 'Buscar y emparejados'
                              : 'Buscar dispositivos',
                        ),
                      );
                      return stacked
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                selector,
                                const SizedBox(height: 10),
                                scan,
                              ],
                            )
                          : Row(
                              children: [
                                Expanded(child: selector),
                                const SizedBox(width: 10),
                                scan,
                              ],
                            );
                    },
                  ),
                  if (_type == ConnectionType.usb) ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      value: _baudRate,
                      decoration: const InputDecoration(
                        labelText: 'Velocidad USB',
                        prefixIcon: Icon(Icons.speed_rounded),
                      ),
                      items: const [9600, 19200, 38400, 57600, 115200, 230400]
                          .map(
                            (baud) => DropdownMenuItem(
                              value: baud,
                              child: Text('$baud baud - 8N1'),
                            ),
                          )
                          .toList(),
                      onChanged: connected || busy
                          ? null
                          : (value) =>
                              setState(() => _baudRate = value ?? 115200),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      FilledButton.icon(
                        onPressed: !connected && !busy && _selected != null
                            ? _connect
                            : null,
                        icon: const Icon(Icons.link_rounded),
                        label: const Text('Conectar y sincronizar'),
                      ),
                      OutlinedButton.icon(
                        onPressed: connected ? _disconnect : null,
                        icon: const Icon(Icons.link_off_rounded),
                        label: const Text('Desconectar'),
                      ),
                      _StatusChip(info: info),
                    ],
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style:
                          TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        if (snapshot != null) ...[
          const SizedBox(height: 14),
          _DeviceSnapshotSummary(snapshot: snapshot),
        ],
      ],
    );
  }

  Future<void> _discover() async {
    setState(() {
      _discovering = true;
      _error = null;
    });
    try {
      final devices =
          await ref.read(connectionControllerProvider).discover(_type);
      if (!mounted) return;
      setState(() => _selected = devices.isEmpty ? null : devices.first);
      if (devices.isEmpty) {
        setState(() => _error = 'No se encontraron dispositivos.');
      }
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _discovering = false);
    }
  }

  Future<void> _connect() async {
    final selected = _selected;
    if (selected == null) return;
    setState(() => _error = null);
    try {
      await ref.read(connectionControllerProvider).connect(
            selected,
            settings: SerialPortSettings(baudRate: _baudRate),
          );
    } catch (error) {
      if (mounted) setState(() => _error = 'No se pudo conectar: $error');
    }
  }

  Future<void> _disconnect() async {
    try {
      await ref.read(connectionControllerProvider).disconnect();
    } catch (error) {
      if (mounted) setState(() => _error = 'No se pudo desconectar: $error');
    }
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.info});

  final EcuConnectionInfo info;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (info.status) {
      EcuConnectionStatus.connected => ('Conectada', Colors.greenAccent),
      EcuConnectionStatus.connecting => ('Conectando', Colors.amberAccent),
      EcuConnectionStatus.error => ('Error', Colors.redAccent),
      EcuConnectionStatus.disconnected => ('Desconectada', Colors.grey),
    };
    return Chip(
      avatar: Icon(Icons.circle, size: 12, color: color),
      label: Text(
        info.device == null ? label : '$label - ${info.device!.name}',
      ),
    );
  }
}

class _DeviceSnapshotSummary extends StatelessWidget {
  const _DeviceSnapshotSummary({required this.snapshot});

  final EcuDeviceSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Sincronizacion ECU',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(
                  label: Text(
                    snapshot.isSyncing
                        ? 'Sincronizando'
                        : snapshot.hasDeviceConfiguration
                            ? 'Completa'
                            : 'Sin datos',
                  ),
                ),
                Chip(
                  label: Text(
                      'Parametros ${snapshot.parameterValues.length}/${11}'),
                ),
                Chip(
                  label: Text(
                    'Calibracion ${snapshot.sensorCalibrationValues.length}/8',
                  ),
                ),
                Chip(label: Text('Tablas ${_tableCount()}/4')),
                if (snapshot.lastSyncAt != null)
                  Chip(
                    label: Text(
                      'Leida ${_time(snapshot.lastSyncAt!)}',
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  int _tableCount() {
    return [
      snapshot.injectionMap,
      snapshot.ignitionMap,
      snapshot.afrMap,
      snapshot.turboPwmMap,
    ].where((map) => map != null).length;
  }

  String _time(DateTime value) {
    String p(int number) => number.toString().padLeft(2, '0');
    return '${p(value.hour)}:${p(value.minute)}:${p(value.second)}';
  }
}
