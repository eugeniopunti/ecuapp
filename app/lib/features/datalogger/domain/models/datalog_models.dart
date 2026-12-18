import '../../../../core/models/connection_models.dart';

class DatalogSession {
  const DatalogSession({
    required this.id,
    required this.startedAt,
    required this.transport,
    required this.deviceName,
    this.endedAt,
  });

  final int id;
  final DateTime startedAt;
  final DateTime? endedAt;
  final ConnectionType transport;
  final String deviceName;
}

class DatalogPoint {
  const DatalogPoint({
    required this.sessionId,
    required this.timestamp,
    required this.sequence,
    required this.command,
    required this.rawValue,
    required this.engineeringValue,
    this.row,
    this.column,
  });

  final int sessionId;
  final DateTime timestamp;
  final int sequence;
  final int command;
  final int rawValue;
  final double engineeringValue;
  final int? row;
  final int? column;
}
