import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/calibration_map.dart';
import '../../../../core/models/connection_models.dart';
import '../../../../core/models/control_settings.dart';
import '../../../connection/domain/providers/connection_providers.dart';
import '../../../dashboard/domain/providers/dashboard_providers.dart';
import '../../../maps/presentation/widgets/map_workbench_card.dart';
import '../../domain/models/ecu_profile.dart';
import '../../domain/providers/profiles_providers.dart';

class ProfilesPage extends ConsumerStatefulWidget {
  const ProfilesPage({super.key});

  @override
  ConsumerState<ProfilesPage> createState() => _ProfilesPageState();
}

class _ProfilesPageState extends ConsumerState<ProfilesPage> {
  static const _activeId = 'ecu-active';

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final Map<String, TextEditingController> _parameterControllers = {};

  String? _selectedId;
  EcuProfile? _draft;
  bool _sending = false;
  String? _operationError;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    for (final controller in _parameterControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(profilesProvider);
    final connection = ref.watch(connectionStatusStreamProvider).maybeWhen(
          data: (value) => value,
          orElse: () => EcuConnectionStatus.disconnected,
        );
    final telemetry = ref.watch(currentTelemetryProvider);

    _ensureSelection(state);
    final isActive = _selectedId == _activeId;
    final original = isActive
        ? state.ecuActiveProfile
        : state.profiles.where((p) => p.id == _selectedId).firstOrNull;
    final dirty = !isActive &&
        _draft != null &&
        original != null &&
        _configurationJson(_draft!) != _configurationJson(original);

    return Column(
      children: [
        _toolbar(state, connection, dirty, isActive),
        const SizedBox(height: 12),
        if (_operationError != null)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.error.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: Theme.of(context).colorScheme.error.withOpacity(0.5),
              ),
            ),
            child: Text(_operationError!),
          ),
        Expanded(
          child: isActive
              ? _activeView(state.ecuActiveProfile, connection)
              : _draft == null
                  ? const Center(child: Text('Crea o selecciona un perfil.'))
                  : Form(
                      key: _formKey,
                      child: ListView(
                        children: [
                          _identityCard(dirty),
                          const SizedBox(height: 12),
                          _parametersCard(),
                          const SizedBox(height: 12),
                          MapWorkbenchCard(
                            map: _draft!.injectionMap,
                            currentRpm: telemetry.rpm,
                            currentMap: telemetry.mapKpa,
                            onMapChanged: (map) =>
                                _updateMap(injectionMap: map),
                          ),
                          const SizedBox(height: 12),
                          MapWorkbenchCard(
                            map: _draft!.ignitionMap,
                            currentRpm: telemetry.rpm,
                            currentMap: telemetry.mapKpa,
                            onMapChanged: (map) => _updateMap(ignitionMap: map),
                          ),
                          const SizedBox(height: 12),
                          MapWorkbenchCard(
                            map: _draft!.afrMap,
                            currentRpm: telemetry.rpm,
                            currentMap: telemetry.mapKpa,
                            onMapChanged: (map) => _updateMap(afrMap: map),
                          ),
                          const SizedBox(height: 12),
                          MapWorkbenchCard(
                            map: _draft!.turboPwmMap,
                            currentRpm: telemetry.rpm,
                            currentMap: telemetry.mapKpa,
                            onMapChanged: (map) => _updateMap(turboPwmMap: map),
                          ),
                        ],
                      ),
                    ),
        ),
      ],
    );
  }

  Widget _toolbar(
    ProfilesState state,
    EcuConnectionStatus connection,
    bool dirty,
    bool isActive,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 280,
              child: DropdownButtonFormField<String>(
                value: _selectedId,
                decoration: const InputDecoration(
                  labelText: 'Perfil',
                  prefixIcon: Icon(Icons.library_books_rounded),
                ),
                items: [
                  const DropdownMenuItem(
                    value: _activeId,
                    child: Row(
                      children: [
                        Icon(Icons.lock_rounded, size: 18),
                        SizedBox(width: 8),
                        Text('Activo'),
                      ],
                    ),
                  ),
                  ...state.profiles.map(
                    (profile) => DropdownMenuItem(
                      value: profile.id,
                      child:
                          Text(profile.name, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
                onChanged: (id) {
                  if (id != null) _select(id, state);
                },
              ),
            ),
            if (isActive)
              const Chip(
                avatar: Icon(Icons.visibility_rounded, size: 17),
                label: Text('Solo lectura'),
              ),
            if (dirty)
              const Chip(
                avatar: Icon(Icons.edit_rounded, size: 17),
                label: Text('Cambios sin guardar'),
              ),
            if (!isActive && _draft?.isSentToEcu == false)
              const Chip(
                avatar: Icon(Icons.cloud_upload_outlined, size: 17),
                label: Text('Pendiente de enviar'),
              ),
            if (!isActive && _draft?.isSentToEcu == true)
              const Chip(
                avatar: Icon(Icons.verified_rounded, size: 17),
                label: Text('Verificado en ECU'),
              ),
            OutlinedButton.icon(
              onPressed: _createProfile,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Nuevo'),
            ),
            if (!isActive && _draft != null) ...[
              OutlinedButton.icon(
                onPressed: _duplicate,
                icon: const Icon(Icons.copy_rounded),
                label: const Text('Duplicar'),
              ),
              OutlinedButton.icon(
                onPressed: _delete,
                icon: const Icon(Icons.delete_outline_rounded),
                label: const Text('Eliminar'),
              ),
              FilledButton.icon(
                onPressed: _sending ? null : _save,
                icon: const Icon(Icons.save_rounded),
                label: const Text('Guardar'),
              ),
              FilledButton.icon(
                onPressed:
                    connection == EcuConnectionStatus.connected && !_sending
                        ? _confirmSend
                        : null,
                icon: _sending
                    ? const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_rounded),
                label: Text(_sending ? 'Enviando...' : 'Enviar a ECU'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _activeView(
    EcuProfile? active,
    EcuConnectionStatus connection,
  ) {
    return ListView(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Activo',
                              style: Theme.of(context).textTheme.headlineSmall),
                          const SizedBox(height: 4),
                          const Text(
                            'Configuracion actualmente verificada en la ECU.',
                          ),
                        ],
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: connection == EcuConnectionStatus.connected
                          ? _readEcu
                          : null,
                      icon: const Icon(Icons.download_rounded),
                      label: const Text('Leer ECU'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (active == null)
                  const Text(
                    'Conecta la ECU para obtener parametros y mapas.',
                  )
                else ...[
                  Text(
                    'Ultima sincronizacion: ${_formatDate(active.updatedAt)}',
                  ),
                  const SizedBox(height: 12),
                  _settingsSummary(active.controlSettings),
                ],
              ],
            ),
          ),
        ),
        if (active != null) ...[
          const SizedBox(height: 12),
          _readOnlyMap(active.injectionMap),
          const SizedBox(height: 12),
          _readOnlyMap(active.ignitionMap),
          const SizedBox(height: 12),
          _readOnlyMap(active.afrMap),
          const SizedBox(height: 12),
          _readOnlyMap(active.turboPwmMap),
        ],
      ],
    );
  }

  Widget _readOnlyMap(CalibrationMap map) {
    return IgnorePointer(
      child: Opacity(
        opacity: 0.9,
        child: MapWorkbenchCard(
          map: map,
          currentRpm: 0,
          currentMap: 0,
          onMapChanged: (_) {},
        ),
      ),
    );
  }

  Widget _identityCard(bool dirty) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final stacked = constraints.maxWidth < 650;
            final nameField = TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Nombre'),
              validator: (value) =>
                  value?.trim().isEmpty == true ? 'Nombre requerido' : null,
              onChanged: (_) => setState(() {}),
            );
            final descriptionField = TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Descripcion opcional',
              ),
              onChanged: (_) => setState(() {}),
            );
            return stacked
                ? Column(
                    children: [
                      SizedBox(width: double.infinity, child: nameField),
                      const SizedBox(height: 12),
                      SizedBox(width: double.infinity, child: descriptionField),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(child: nameField),
                      const SizedBox(width: 12),
                      Expanded(child: descriptionField),
                    ],
                  );
          },
        ),
      ),
    );
  }

  Widget _parametersCard() {
    return Card(
      child: ExpansionTile(
        initiallyExpanded: true,
        title: const Text('Parametros y calibracion'),
        subtitle: const Text('Valores enteros segun el contrato de firmware'),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 900
                    ? 4
                    : constraints.maxWidth >= 600
                        ? 3
                        : 1;
                final width =
                    (constraints.maxWidth - (columns - 1) * 10) / columns;
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: _parameterLabels.entries
                      .map(
                        (entry) => SizedBox(
                          width: width,
                          child: TextFormField(
                            controller: _parameterControllers[entry.key],
                            keyboardType: const TextInputType.numberWithOptions(
                                signed: true),
                            decoration: InputDecoration(labelText: entry.value),
                            validator: (value) =>
                                int.tryParse(value ?? '') == null
                                    ? 'Ingresa un entero'
                                    : null,
                            onChanged: (_) => _updateSettingsFromControllers(),
                          ),
                        ),
                      )
                      .toList(),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _settingsSummary(ControlSettings settings) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _valueChip('RPM max', settings.rpmLimit),
        _valueChip('MAP max', settings.mapLimit),
        _valueChip('Ralenti', settings.idleRpm),
        _valueChip('Kp', settings.idleKp),
        _valueChip('Kd', settings.idleKd),
        _valueChip('Dwell', settings.coilDwell),
        _valueChip('Flujo inyector', settings.injectorFlow),
        _valueChip('Enriquecimiento', settings.accelEnrichment),
      ],
    );
  }

  Widget _valueChip(String label, int value) {
    return Chip(label: Text('$label: $value'));
  }

  void _ensureSelection(ProfilesState state) {
    if (_selectedId != null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _selectedId == null) _select(_activeId, state);
    });
  }

  void _select(String id, ProfilesState state) {
    final profile = id == _activeId
        ? state.ecuActiveProfile
        : state.profiles.where((p) => p.id == id).firstOrNull;
    setState(() {
      _selectedId = id;
      _draft = id == _activeId ? null : profile?.copyWith();
      _operationError = null;
    });
    if (_draft != null) _loadControllers(_draft!);
  }

  void _loadControllers(EcuProfile profile) {
    _nameController.text = profile.name;
    _descriptionController.text = profile.description ?? '';
    for (final entry in profile.controlSettings.toJson().entries) {
      final controller = _parameterControllers.putIfAbsent(
        entry.key,
        TextEditingController.new,
      );
      controller.text = '${entry.value}';
    }
  }

  void _updateSettingsFromControllers() {
    final draft = _draft;
    if (draft == null) return;
    int read(String key, int fallback) =>
        int.tryParse(_parameterControllers[key]?.text ?? '') ?? fallback;
    final old = draft.controlSettings;
    setState(() {
      _draft = draft.copyWith(
        controlSettings: ControlSettings(
          engineTempScale: read('engineTempScale', old.engineTempScale),
          matScale: read('matScale', old.matScale),
          mapScale: read('mapScale', old.mapScale),
          tpsScale: read('tpsScale', old.tpsScale),
          engineTempOffset: read('engineTempOffset', old.engineTempOffset),
          matOffset: read('matOffset', old.matOffset),
          mapOffset: read('mapOffset', old.mapOffset),
          tpsOffset: read('tpsOffset', old.tpsOffset),
          rpmLimit: read('rpmLimit', old.rpmLimit),
          mapLimit: read('mapLimit', old.mapLimit),
          idleRpm: read('idleRpm', old.idleRpm),
          idleKd: read('idleKd', old.idleKd),
          idleKp: read('idleKp', old.idleKp),
          coilDwell: read('coilDwell', old.coilDwell),
          injectorOpenTime: read('injectorOpenTime', old.injectorOpenTime),
          injectorFlow: read('injectorFlow', old.injectorFlow),
          turboPwmMultiplier:
              read('turboPwmMultiplier', old.turboPwmMultiplier),
          accelEnrichment: read('accelEnrichment', old.accelEnrichment),
        ),
        clearSentToEcu: true,
        clearSentToEcuAt: true,
      );
    });
  }

  void _updateMap({
    CalibrationMap? injectionMap,
    CalibrationMap? ignitionMap,
    CalibrationMap? afrMap,
    CalibrationMap? turboPwmMap,
  }) {
    final draft = _draft;
    if (draft == null) return;
    setState(() {
      _draft = draft.copyWith(
        injectionMap: injectionMap,
        ignitionMap: ignitionMap,
        afrMap: afrMap,
        turboPwmMap: turboPwmMap,
        clearSentToEcu: true,
        clearSentToEcuAt: true,
      );
    });
  }

  Future<void> _createProfile() async {
    await ref.read(profilesProvider.notifier).saveCurrentProfile(
          name: 'Nuevo perfil',
          description: 'Configuracion local',
        );
    if (!mounted) return;
    final state = ref.read(profilesProvider);
    final created = state.profiles.last;
    _select(created.id, state);
  }

  Future<void> _duplicate() async {
    final draft = _draft;
    if (draft == null) return;
    final duplicate = await ref
        .read(profilesProvider.notifier)
        .duplicateProfile(draft.id, name: '${draft.name} copia');
    if (!mounted || duplicate == null) return;
    _select(duplicate.id, ref.read(profilesProvider));
  }

  Future<void> _delete() async {
    final draft = _draft;
    if (draft == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar perfil'),
        content: Text('Se eliminara "${draft.name}".'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(profilesProvider.notifier).deleteProfile(draft.id);
    if (mounted) _select(_activeId, ref.read(profilesProvider));
  }

  Future<bool> _save() async {
    final draft = _draft;
    if (draft == null || !_formKey.currentState!.validate()) return false;
    _updateSettingsFromControllers();
    final updated = _draft!.copyWith(
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim(),
      clearDescription: _descriptionController.text.trim().isEmpty,
    );
    await ref.read(profilesProvider.notifier).updateProfile(updated);
    if (!mounted) return true;
    setState(() => _draft = updated);
    return true;
  }

  Future<void> _confirmSend() async {
    final draft = _draft;
    if (draft == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enviar perfil a la ECU'),
        content: Text(
          'Se enviara "${draft.name}", se grabara la EEPROM y luego se verificara la configuracion completa.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Enviar y grabar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !await _save()) return;
    setState(() {
      _sending = true;
      _operationError = null;
    });
    try {
      await ref
          .read(connectionControllerProvider)
          .writeProfileToDevice(_draft!);
      if (!mounted) return;
      final state = ref.read(profilesProvider);
      final sent = state.profiles.firstWhere((p) => p.id == _draft!.id);
      _select(sent.id, state);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perfil verificado y grabado en la ECU')),
      );
    } catch (error) {
      if (mounted) {
        setState(() {
          _operationError =
              'No se pudo verificar el envio. La RAM de la ECU puede haber quedado parcialmente actualizada. $error';
        });
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _readEcu() async {
    setState(() => _operationError = null);
    try {
      await ref.read(connectionControllerProvider).readDeviceConfiguration();
    } catch (error) {
      if (mounted) {
        setState(() => _operationError = 'No se pudo leer la ECU: $error');
      }
    }
  }

  String _configurationJson(EcuProfile profile) {
    return jsonEncode({
      'name': profile.name,
      'description': profile.description,
      'settings': profile.controlSettings.toJson(),
      'injection': profile.injectionMap.toJson(),
      'ignition': profile.ignitionMap.toJson(),
      'afr': profile.afrMap.toJson(),
      'turbo': profile.turboPwmMap.toJson(),
    });
  }

  String _formatDate(DateTime date) {
    String p(int value) => value.toString().padLeft(2, '0');
    return '${date.year}-${p(date.month)}-${p(date.day)} ${p(date.hour)}:${p(date.minute)}';
  }

  static const _parameterLabels = <String, String>{
    'rpmLimit': 'Limite maximo RPM',
    'mapLimit': 'Limite maximo MAP',
    'idleRpm': 'RPM ralenti',
    'idleKd': 'PID ralenti Kd',
    'idleKp': 'PID ralenti Kp',
    'coilDwell': 'Dwell bobina',
    'injectorOpenTime': 'Apertura inyector',
    'injectorFlow': 'Flujo inyector (mg/s)',
    'turboPwmMultiplier': 'Multiplicador PWM turbo',
    'accelEnrichment': 'Enriquecimiento aceleracion',
    'engineTempScale': 'Escala temp. motor',
    'engineTempOffset': 'Offset temp. motor',
    'matScale': 'Escala MAT',
    'matOffset': 'Offset MAT',
    'mapScale': 'Escala MAP',
    'mapOffset': 'Offset MAP',
    'tpsScale': 'Escala TPS',
    'tpsOffset': 'Offset TPS',
  };
}

extension _FirstOrNull<E> on Iterable<E> {
  E? get firstOrNull => isEmpty ? null : first;
}
