import 'package:app_ecu/core/models/connection_models.dart';
import 'package:app_ecu/core/protocol/ecu_commands.dart';
import 'package:app_ecu/features/connection/data/repositories/mock_ecu_device_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('simulador conecta y entrega la configuracion completa', () async {
    final repository = MockEcuDeviceRepository();
    final devices = await repository.discover(ConnectionType.mock);

    expect(devices, hasLength(1));
    await repository.connect(devices.first);
    final snapshot = await repository.requestAll();

    expect(snapshot.sensorCalibrationValues.length,
        EcuCommands.sensorCalibration.length);
    expect(snapshot.parameterValues.length, EcuCommands.parameters.length);
    expect(snapshot.injectionMap?.rowCount, 16);
    expect(snapshot.injectionMap?.columnCount, 16);
    expect(snapshot.ignitionMap, isNotNull);
    expect(snapshot.afrMap, isNotNull);
    expect(snapshot.turboPwmMap, isNotNull);

    await repository.stopRealtime();
    await repository.disconnect();
  });
}
