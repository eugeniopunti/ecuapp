import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/control_settings.dart';
import '../../domain/providers/control_providers.dart';

class ControlPage extends ConsumerStatefulWidget {
  const ControlPage({super.key});

  @override
  ConsumerState<ControlPage> createState() => _ControlPageState();
}

class _ControlPageState extends ConsumerState<ControlPage> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _controllers = {};

  static const _groups = <String, List<_ParameterField>>{
    'Limites y control': [
      _ParameterField('rpmLimit', 'Limite maximo RPM', 1000, 12000),
      _ParameterField('mapLimit', 'Limite maximo MAP', 0, 400),
      _ParameterField('idleRpm', 'RPM de ralenti', 400, 2500),
      _ParameterField('idleKp', 'PID ralenti Kp', -100000, 100000),
      _ParameterField('idleKd', 'PID ralenti Kd', -100000, 100000),
    ],
    'Encendido, inyeccion y turbo': [
      _ParameterField('coilDwell', 'Dwell bobina', 0, 100000),
      _ParameterField(
          'injectorOpenTime', 'Tiempo apertura inyector', 0, 100000),
      _ParameterField('injectorFlow', 'Flujo inyector (mg/s)', 0, 1000000),
      _ParameterField(
          'turboPwmMultiplier', 'Multiplicador PWM turbo', 0, 100000),
      _ParameterField(
          'accelEnrichment', 'Enriquecimiento aceleracion', 0, 100000),
    ],
    'Calibracion de sensores': [
      _ParameterField(
          'engineTempScale', 'Escala temperatura motor', -1000000, 1000000),
      _ParameterField(
          'engineTempOffset', 'Offset temperatura motor', -1000000, 1000000),
      _ParameterField('matScale', 'Escala MAT', -1000000, 1000000),
      _ParameterField('matOffset', 'Offset MAT', -1000000, 1000000),
      _ParameterField('mapScale', 'Escala MAP', -1000000, 1000000),
      _ParameterField('mapOffset', 'Offset MAP', -1000000, 1000000),
      _ParameterField('tpsScale', 'Escala TPS', -1000000, 1000000),
      _ParameterField('tpsOffset', 'Offset TPS', -1000000, 1000000),
    ],
  };

  @override
  void initState() {
    super.initState();
    _load(ref.read(controlSettingsProvider));
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: ListView(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Parametros de configuracion',
                        style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 4),
                    const Text(
                      'Los cambios son locales. Para transmitirlos, guardalos en un perfil y usa Enviar a ECU.',
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save_rounded),
                label: const Text('Guardar local'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ..._groups.entries.map(
            (group) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(group.key,
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 12),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final columns = constraints.maxWidth >= 720 ? 3 : 1;
                          final width =
                              (constraints.maxWidth - (columns - 1) * 12) /
                                  columns;
                          return Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: group.value
                                .map(
                                  (field) => SizedBox(
                                    width: width,
                                    child: TextFormField(
                                      controller: _controllers[field.key],
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                        signed: true,
                                      ),
                                      decoration: InputDecoration(
                                          labelText: field.label),
                                      validator: (value) {
                                        final parsed =
                                            int.tryParse(value ?? '');
                                        if (parsed == null)
                                          return 'Ingresa un entero';
                                        if (parsed < field.min ||
                                            parsed > field.max) {
                                          return 'Rango ${field.min} a ${field.max}';
                                        }
                                        return null;
                                      },
                                    ),
                                  ),
                                )
                                .toList(),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _load(ControlSettings settings) {
    for (final entry in settings.toJson().entries) {
      _controllers[entry.key] = TextEditingController(text: '${entry.value}');
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    int read(String key) => int.parse(_controllers[key]!.text);
    final next = ControlSettings(
      engineTempScale: read('engineTempScale'),
      matScale: read('matScale'),
      mapScale: read('mapScale'),
      tpsScale: read('tpsScale'),
      engineTempOffset: read('engineTempOffset'),
      matOffset: read('matOffset'),
      mapOffset: read('mapOffset'),
      tpsOffset: read('tpsOffset'),
      rpmLimit: read('rpmLimit'),
      mapLimit: read('mapLimit'),
      idleRpm: read('idleRpm'),
      idleKd: read('idleKd'),
      idleKp: read('idleKp'),
      coilDwell: read('coilDwell'),
      injectorOpenTime: read('injectorOpenTime'),
      injectorFlow: read('injectorFlow'),
      turboPwmMultiplier: read('turboPwmMultiplier'),
      accelEnrichment: read('accelEnrichment'),
    );
    ref.read(controlSettingsProvider.notifier).update(next);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Parametros guardados localmente')),
    );
  }
}

class _ParameterField {
  const _ParameterField(this.key, this.label, this.min, this.max);

  final String key;
  final String label;
  final int min;
  final int max;
}
