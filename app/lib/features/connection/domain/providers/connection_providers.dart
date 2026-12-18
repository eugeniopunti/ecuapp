import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/connection_models.dart';
import '../../../../core/models/control_settings.dart';
import '../../../../core/models/ecu_device_snapshot.dart';
import '../../../../core/services/ecu_device_repository.dart';
import '../../../../shared/providers/repository_providers.dart';
import '../../../control/domain/providers/control_providers.dart';
import '../../../maps/domain/providers/maps_providers.dart';
import '../../../profiles/domain/models/ecu_profile.dart';
import '../../../profiles/domain/providers/profiles_providers.dart';

final connectionStatusStreamProvider =
    StreamProvider<EcuConnectionStatus>((ref) {
  final repo = ref.watch(ecuDeviceRepositoryProvider);
  return repo.watchConnection().map((info) => info.status);
});

final connectionInfoStreamProvider = StreamProvider<EcuConnectionInfo>((ref) {
  return ref.watch(ecuDeviceRepositoryProvider).watchConnection();
});

final discoveredDevicesProvider =
    StateProvider<List<EcuConnectionDevice>>((ref) => const []);

final ecuDeviceSnapshotProvider = StreamProvider<EcuDeviceSnapshot>((ref) {
  final repo = ref.watch(ecuDeviceRepositoryProvider);
  return repo.watchSnapshot();
});

final connectionControllerProvider = Provider<ConnectionController>((ref) {
  return ConnectionController(
    ref,
    ref.watch(ecuDeviceRepositoryProvider),
  );
});

class ConnectionController {
  ConnectionController(
    this._ref,
    this._ecuDeviceRepository,
  );

  final Ref _ref;
  final EcuDeviceRepository _ecuDeviceRepository;

  Future<List<EcuConnectionDevice>> discover(ConnectionType type) async {
    final devices = await _ecuDeviceRepository.discover(type);
    _ref.read(discoveredDevicesProvider.notifier).state = devices;
    return devices;
  }

  Future<void> connect(
    EcuConnectionDevice device, {
    SerialPortSettings settings = const SerialPortSettings(),
  }) async {
    await _ecuDeviceRepository.connect(device, settings: settings);
    final snapshot = await _ecuDeviceRepository.requestAll();
    _syncDeviceProfile(snapshot);
  }

  Future<void> disconnect() async {
    await _ecuDeviceRepository.stopRealtime();
    await _ecuDeviceRepository.disconnect();
  }

  Future<void> readDeviceConfiguration() async {
    final snapshot = await _ecuDeviceRepository.requestStoredConfiguration();
    _syncDeviceProfile(snapshot);
  }

  Future<void> writeProfileToDevice(EcuProfile profile) async {
    await _ecuDeviceRepository.writeControlSettings(profile.controlSettings);
    await _ecuDeviceRepository.writeCalibrationMaps(
      injectionMap: profile.injectionMap,
      ignitionMap: profile.ignitionMap,
      afrMap: profile.afrMap,
      turboPwmMap: profile.turboPwmMap,
    );
    await _ecuDeviceRepository.burnToEeprom();
    final verified = await _ecuDeviceRepository.requestStoredConfiguration();
    final verifiedProfile = _buildDeviceProfileFromSnapshot(verified);
    if (!_configurationMatches(profile, verifiedProfile)) {
      throw StateError(
        'La verificacion posterior no coincide con el perfil enviado.',
      );
    }
    await _ref.read(profilesProvider.notifier).markProfileSentToEcu(
          profile.id,
          verifiedProfile,
        );
  }

  bool _configurationMatches(EcuProfile expected, EcuProfile actual) {
    Map<String, Object> comparable(EcuProfile profile) => {
          'settings': profile.controlSettings.toJson(),
          'injection': profile.injectionMap.toJson(),
          'ignition': profile.ignitionMap.toJson(),
          'afr': profile.afrMap.toJson(),
          'turbo': profile.turboPwmMap.toJson(),
        };
    return jsonEncode(comparable(expected)) == jsonEncode(comparable(actual));
  }

  Future<void> burnToEeprom() async {
    await _ecuDeviceRepository.burnToEeprom();
  }

  void _syncDeviceProfile(EcuDeviceSnapshot snapshot) {
    _ref.read(profilesProvider.notifier).setEcuActiveProfile(
          _buildDeviceProfileFromSnapshot(snapshot),
        );
  }

  EcuProfile _buildDeviceProfileFromSnapshot(EcuDeviceSnapshot snapshot) {
    final controlSettings = _ref.read(controlSettingsProvider);
    final maps = _ref.read(mapsProvider);
    return EcuProfile(
      id: 'ecu-active',
      name: 'Configuracion activa ECU',
      description: 'Snapshot leido desde la ECU',
      isSentToEcu: false,
      sentToEcuAt: null,
      controlSettings: _controlSettingsFromSnapshot(snapshot, controlSettings),
      injectionMap: snapshot.injectionMap ?? maps.injectionMap,
      ignitionMap: snapshot.ignitionMap ?? maps.ignitionMap,
      afrMap: snapshot.afrMap ?? maps.afrMap,
      turboPwmMap: snapshot.turboPwmMap ?? maps.turboPwmMap,
      updatedAt: DateTime.now(),
    );
  }

  ControlSettings _controlSettingsFromSnapshot(
    EcuDeviceSnapshot snapshot,
    ControlSettings fallback,
  ) {
    int readInt(int command, int defaultValue) {
      return snapshot.parameterValues[command] ?? defaultValue;
    }

    return fallback.copyWith(
      engineTempScale:
          snapshot.sensorCalibrationValues[0x15] ?? fallback.engineTempScale,
      matScale: snapshot.sensorCalibrationValues[0x16] ?? fallback.matScale,
      mapScale: snapshot.sensorCalibrationValues[0x17] ?? fallback.mapScale,
      tpsScale: snapshot.sensorCalibrationValues[0x18] ?? fallback.tpsScale,
      engineTempOffset:
          snapshot.sensorCalibrationValues[0x19] ?? fallback.engineTempOffset,
      matOffset: snapshot.sensorCalibrationValues[0x1A] ?? fallback.matOffset,
      mapOffset: snapshot.sensorCalibrationValues[0x1B] ?? fallback.mapOffset,
      tpsOffset: snapshot.sensorCalibrationValues[0x1C] ?? fallback.tpsOffset,
      rpmLimit: readInt(0x2E, fallback.rpmLimit),
      mapLimit: readInt(0x2F, fallback.mapLimit),
      idleRpm: readInt(0x30, fallback.idleRpm),
      idleKd: readInt(0x31, fallback.idleKd),
      idleKp: readInt(0x32, fallback.idleKp),
      coilDwell: readInt(0x33, fallback.coilDwell),
      injectorOpenTime: readInt(0x34, fallback.injectorOpenTime),
      injectorFlow: readInt(0x35, fallback.injectorFlow),
      turboPwmMultiplier: readInt(0x36, fallback.turboPwmMultiplier),
      accelEnrichment: readInt(0x37, fallback.accelEnrichment),
    );
  }
}
