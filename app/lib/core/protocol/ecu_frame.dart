import 'dart:typed_data';

class EcuFrame {
  const EcuFrame({
    required this.command,
    required this.payload,
  });

  final int command;
  final Uint8List payload;

  int get length => payload.length;

  bool get isReadResponse => length == 0;
  bool get isInt32 => length == 4;
  bool get isTableCell => length == 6;

  int? get row => isTableCell ? payload[0] : null;
  int? get column => isTableCell ? payload[1] : null;

  int readInt32() {
    final offset = isTableCell ? 2 : 0;
    if (payload.length < offset + 4) {
      throw StateError('Payload too short for int32');
    }

    var value = payload[offset] |
        (payload[offset + 1] << 8) |
        (payload[offset + 2] << 16) |
        (payload[offset + 3] << 24);

    if ((value & 0x80000000) != 0) {
      value -= 0x100000000;
    }

    return value;
  }
}
