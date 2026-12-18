import 'connection_models.dart';

class TelemetryEvent {
  const TelemetryEvent({
    required this.timestamp,
    required this.sequence,
    required this.command,
    required this.rawValue,
    required this.transport,
    this.row,
    this.column,
  });

  final DateTime timestamp;
  final int sequence;
  final int command;
  final int rawValue;
  final ConnectionType transport;
  final int? row;
  final int? column;
}
