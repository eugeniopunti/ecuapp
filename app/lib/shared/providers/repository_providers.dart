import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/connection_repository.dart';
import '../../core/services/ecu_device_repository.dart';
import '../../core/services/telemetry_repository.dart';
import '../../features/connection/data/repositories/mock_ecu_device_repository.dart';
import '../../features/connection/data/repositories/mock_connection_repository.dart';
import '../../features/control/data/repositories/control_settings_repository.dart';
import '../../features/dashboard/data/repositories/ecu_device_telemetry_repository.dart';
import '../../features/maps/data/repositories/maps_repository.dart';
import '../../features/profiles/data/repositories/profiles_repository.dart';

final telemetryRepositoryProvider = Provider<TelemetryRepository>((ref) {
  return EcuDeviceTelemetryRepository(ref.watch(ecuDeviceRepositoryProvider));
});

final connectionRepositoryProvider = Provider<ConnectionRepository>((ref) {
  return MockConnectionRepository();
});

final ecuDeviceRepositoryProvider = Provider<EcuDeviceRepository>((ref) {
  return MockEcuDeviceRepository();
});

final controlSettingsRepositoryProvider = Provider<ControlSettingsRepository>((ref) {
  return ControlSettingsRepository();
});

final mapsRepositoryProvider = Provider<MapsRepository>((ref) {
  return MapsRepository();
});

final profilesRepositoryProvider = Provider<ProfilesRepository>((ref) {
  return ProfilesRepository();
});

