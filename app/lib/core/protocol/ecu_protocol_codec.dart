import 'dart:typed_data';

import '../contracts/ecu_serial_contract.dart';
import 'ecu_frame.dart';

enum _RxState { idle, command, length, data, checksum }

class EcuProtocolCodec {
  static Uint8List readRequest(int command) {
    return Uint8List.fromList([
      EcuSerialContract.startByte,
      command & 0xFF,
      0x00,
      command & 0xFF,
    ]);
  }

  static Uint8List writeInt32(int command, int value) {
    final payload = _int32LittleEndian(value);
    return _frame(command, payload);
  }

  static Uint8List writeTableCell({
    required int command,
    required int row,
    required int column,
    required int value,
  }) {
    return _frame(
      command,
      Uint8List.fromList([
        row & 0xFF,
        column & 0xFF,
        ..._int32LittleEndian(value),
      ]),
    );
  }

  static Uint8List _frame(int command, Uint8List payload) {
    final bytes = <int>[
      EcuSerialContract.startByte,
      command & 0xFF,
      payload.length & 0xFF,
      ...payload,
    ];
    bytes.add(checksum(command, payload.length, payload));
    return Uint8List.fromList(bytes);
  }

  static int checksum(int command, int length, Iterable<int> payload) {
    var sum = (command + length) & 0xFF;
    for (final byte in payload) {
      sum = (sum + byte) & 0xFF;
    }
    return sum;
  }

  static Uint8List _int32LittleEndian(int value) {
    return Uint8List.fromList([
      value & 0xFF,
      (value >> 8) & 0xFF,
      (value >> 16) & 0xFF,
      (value >> 24) & 0xFF,
    ]);
  }
}

class EcuProtocolDecoder {
  _RxState _state = _RxState.idle;
  int _command = 0;
  int _length = 0;
  int _checksum = 0;
  int _index = 0;
  final List<int> _payload = <int>[];

  List<EcuFrame> addBytes(List<int> bytes) {
    final frames = <EcuFrame>[];

    for (final rawByte in bytes) {
      final byte = rawByte & 0xFF;

      switch (_state) {
        case _RxState.idle:
          if (byte == EcuSerialContract.startByte) {
            _state = _RxState.command;
            _checksum = 0;
            _payload.clear();
          }
          break;
        case _RxState.command:
          _command = byte;
          _checksum = (_checksum + byte) & 0xFF;
          _state = _RxState.length;
          break;
        case _RxState.length:
          _length = byte;
          _checksum = (_checksum + byte) & 0xFF;
          _index = 0;
          _payload.clear();
          _state = _length == 0 ? _RxState.checksum : _RxState.data;
          break;
        case _RxState.data:
          _payload.add(byte);
          _checksum = (_checksum + byte) & 0xFF;
          _index++;
          if (_index >= _length) {
            _state = _RxState.checksum;
          }
          break;
        case _RxState.checksum:
          if (byte == _checksum) {
            frames.add(EcuFrame(
              command: _command,
              payload: Uint8List.fromList(_payload),
            ));
          }
          _state = _RxState.idle;
          break;
      }
    }

    return frames;
  }
}
