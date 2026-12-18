import 'dart:typed_data';

import 'package:app_ecu/core/protocol/ecu_protocol_codec.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('EcuProtocolCodec', () {
    test('crea una solicitud de lectura valida', () {
      expect(
        EcuProtocolCodec.readRequest(0x05),
        Uint8List.fromList([0xAA, 0x05, 0x00, 0x05]),
      );
    });

    test('codifica int32 little endian y checksum', () {
      expect(
        EcuProtocolCodec.writeInt32(0x2E, 0x01020304),
        Uint8List.fromList([
          0xAA,
          0x2E,
          0x04,
          0x04,
          0x03,
          0x02,
          0x01,
          0x3C,
        ]),
      );
    });

    test('decodifica frames fragmentados y concatenados', () {
      final decoder = EcuProtocolDecoder();
      final first = EcuProtocolCodec.writeInt32(0x05, 1500);
      final second = EcuProtocolCodec.writeTableCell(
        command: 0x60,
        row: 2,
        column: 3,
        value: 72500,
      );

      expect(decoder.addBytes(first.sublist(0, 3)), isEmpty);
      final frames = decoder.addBytes([
        ...first.sublist(3),
        ...second,
      ]);

      expect(frames, hasLength(2));
      expect(frames.first.command, 0x05);
      expect(frames.first.readInt32(), 1500);
      expect(frames.last.row, 2);
      expect(frames.last.column, 3);
      expect(frames.last.readInt32(), 72500);
    });

    test('descarta un frame con checksum invalido', () {
      final decoder = EcuProtocolDecoder();
      final bytes = EcuProtocolCodec.writeInt32(0x05, 900).toList();
      bytes[bytes.length - 1] ^= 0xFF;
      expect(decoder.addBytes(bytes), isEmpty);
    });
  });
}
