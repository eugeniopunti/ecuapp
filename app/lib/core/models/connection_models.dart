enum EcuConnectionStatus { disconnected, connecting, connected, error }

enum ConnectionType { usb, bluetooth, mock }

class EcuConnectionDevice {
  const EcuConnectionDevice({
    required this.id,
    required this.name,
    required this.type,
    this.description,
  });

  final String id;
  final String name;
  final ConnectionType type;
  final String? description;
}

class SerialPortSettings {
  const SerialPortSettings({
    this.baudRate = 115200,
    this.dataBits = 8,
    this.stopBits = 1,
    this.parity = 0,
  });

  final int baudRate;
  final int dataBits;
  final int stopBits;
  final int parity;
}

class EcuConnectionInfo {
  const EcuConnectionInfo({
    required this.status,
    this.type,
    this.device,
    this.message,
  });

  final EcuConnectionStatus status;
  final ConnectionType? type;
  final EcuConnectionDevice? device;
  final String? message;

  static const disconnected = EcuConnectionInfo(
    status: EcuConnectionStatus.disconnected,
  );
}
