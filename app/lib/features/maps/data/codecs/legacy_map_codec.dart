import '../../../../core/models/calibration_map.dart';

class LegacyMapCodec {
  static const _colsPerRowLegacy = 16;

  static List<String> encodeWritePayload({
    required CalibrationMap map,
    required double valueScale,
  }) {
    final payload = <String>[];
    for (int i = 0; i < map.values.length; i++) {
      for (int j = 0; j < map.values[i].length; j++) {
        final isAxisCell = j == 0 || i == map.values.length - 1;
        final raw = isAxisCell ? map.values[i][j] : map.values[i][j] * valueScale;
        payload.add(raw.round().toString());
      }
    }
    return payload;
  }

  static CalibrationMap decodeReadPayload({
    required CalibrationMap base,
    required String response,
    required double valueScale,
  }) {
    final parts = response
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final values = base.values.map((e) => List<double>.from(e)).toList();
    for (int i = 0; i < values.length; i++) {
      for (int j = 0; j < values[i].length; j++) {
        final index = i * _colsPerRowLegacy + j;
        if (index >= parts.length) continue;
        final parsed = double.tryParse(parts[index]);
        if (parsed == null) continue;

        final isAxisCell = j == 0 || i == values.length - 1;
        values[i][j] = isAxisCell ? parsed : parsed / valueScale;
      }
    }

    return base.copyWith(values: values);
  }
}
