import '../models/calibration_map.dart';
import '../models/connection_models.dart';
import '../models/control_settings.dart';
import '../models/ecu_device_snapshot.dart';
import '../models/telemetry_event.dart';

abstract class EcuDeviceRepository {
  Stream<EcuDeviceSnapshot> watchSnapshot();

  Stream<EcuConnectionInfo> watchConnection();

  Stream<TelemetryEvent> watchEvents();

  Future<List<EcuConnectionDevice>> discover(ConnectionType type);

  Future<void> connect(
    EcuConnectionDevice device, {
    SerialPortSettings settings = const SerialPortSettings(),
  });

  Future<void> disconnect();

  Future<EcuDeviceSnapshot> requestAll();

  Future<EcuDeviceSnapshot> requestStoredConfiguration();

  Future<void> stopRealtime();

  Future<void> writeControlSettings(ControlSettings settings);

  Future<void> writeCalibrationMaps({
    required CalibrationMap injectionMap,
    required CalibrationMap ignitionMap,
    required CalibrationMap afrMap,
    required CalibrationMap turboPwmMap,
  });

  Future<void> writeParameter(int command, int value);

  Future<void> writeTableCell({
    required int command,
    required int row,
    required int column,
    required int value,
  });

  Future<void> burnToEeprom();
}
