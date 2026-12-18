import 'package:flutter/material.dart';

import '../../domain/providers/dashboard_metric_config.dart';

class DashboardRangeEditor extends StatefulWidget {
  const DashboardRangeEditor({
    super.key,
    required this.configs,
    required this.ranges,
    required this.onSave,
  });

  final List<DashboardMetricConfig> configs;
  final Map<String, GaugeRange> ranges;
  final ValueChanged<Map<String, GaugeRange>> onSave;

  @override
  State<DashboardRangeEditor> createState() => _DashboardRangeEditorState();
}

class _DashboardRangeEditorState extends State<DashboardRangeEditor> {
  final _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _minControllers;
  late final Map<String, TextEditingController> _maxControllers;

  @override
  void initState() {
    super.initState();
    _minControllers = {
      for (final config in widget.configs)
        config.id: TextEditingController(
          text: _rangeFor(config).min.toStringAsFixed(2),
        ),
    };
    _maxControllers = {
      for (final config in widget.configs)
        config.id: TextEditingController(
          text: _rangeFor(config).max.toStringAsFixed(2),
        ),
    };
  }

  @override
  void dispose() {
    for (final controller in _minControllers.values) {
      controller.dispose();
    }
    for (final controller in _maxControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 10, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Rangos del dashboard',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              IconButton(
                tooltip: 'Cerrar',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: Form(
            key: _formKey,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 620 ? 2 : 1;
                return GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    mainAxisExtent: 132,
                  ),
                  itemCount: widget.configs.length,
                  itemBuilder: (context, index) {
                    final config = widget.configs[index];
                    return _RangeFields(
                      config: config,
                      minController: _minControllers[config.id]!,
                      maxController: _maxControllers[config.id]!,
                    );
                  },
                );
              },
            ),
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            key: const Key('save-dashboard-ranges'),
            onPressed: _save,
            icon: const Icon(Icons.save_rounded),
            label: const Text('Guardar rangos'),
          ),
        ),
      ],
    );
  }

  GaugeRange _rangeFor(DashboardMetricConfig config) {
    return widget.ranges[config.id] ?? config.defaultRange;
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final result = <String, GaugeRange>{
      for (final config in widget.configs)
        config.id: GaugeRange(
          min: double.parse(_minControllers[config.id]!.text),
          max: double.parse(_maxControllers[config.id]!.text),
        ),
    };
    widget.onSave(result);
  }
}

class _RangeFields extends StatelessWidget {
  const _RangeFields({
    required this.config,
    required this.minController,
    required this.maxController,
  });

  final DashboardMetricConfig config;
  final TextEditingController minController;
  final TextEditingController maxController;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.035),
        border: Border.all(color: Colors.white10),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${config.label} [${config.unit}]',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    key: Key('range-${config.id}-min'),
                    controller: minController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Minimo',
                      isDense: true,
                    ),
                    validator: _numericValidator,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    key: Key('range-${config.id}-max'),
                    controller: maxController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Maximo',
                      isDense: true,
                    ),
                    validator: (value) {
                      final numericError = _numericValidator(value);
                      if (numericError != null) return numericError;
                      final min = double.tryParse(minController.text);
                      final max = double.tryParse(value!);
                      if (min != null && max != null && max <= min) {
                        return 'Debe ser mayor';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String? _numericValidator(String? value) {
    if (value == null || double.tryParse(value) == null) {
      return 'Numero invalido';
    }
    return null;
  }
}
