import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/providers/dashboard_metric_config.dart';

class DashboardGaugeRangeStorage {
  static const _key = 'dashboard_gauge_ranges_v1';

  Future<Map<String, GaugeRange>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return {};

    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) return {};

    final result = <String, GaugeRange>{};
    for (final entry in decoded.entries) {
      final value = entry.value;
      if (value is Map<String, dynamic>) {
        final min = _toDouble(value['min']);
        final max = _toDouble(value['max']);
        if (min != null && max != null && min < max) {
          result[entry.key] = GaugeRange(min: min, max: max);
        }
      }
    }
    return result;
  }

  Future<void> save(Map<String, GaugeRange> ranges) async {
    final prefs = await SharedPreferences.getInstance();
    final payload = <String, Map<String, double>>{
      for (final entry in ranges.entries)
        entry.key: {'min': entry.value.min, 'max': entry.value.max},
    };
    await prefs.setString(_key, jsonEncode(payload));
  }

  double? _toDouble(Object? value) {
    if (value is num) return value.toDouble();
    return null;
  }
}
