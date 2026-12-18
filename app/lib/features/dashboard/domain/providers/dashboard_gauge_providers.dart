import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/dashboard_gauge_range_storage.dart';
import 'dashboard_metric_config.dart';

const dashboardMetricConfigs = <DashboardMetricConfig>[
  DashboardMetricConfig(
    id: 'rpm',
    label: 'RPM',
    unit: 'rpm',
    gaugeType: GaugeType.semi,
    defaultRange: GaugeRange(min: 700, max: 7000),
    policy: GaugePolicy(
      behavior: GaugeBehavior.centerBest,
      center: 0.45,
      goodBandHalfWidth: 0.22,
    ),
  ),
  DashboardMetricConfig(
    id: 'map',
    label: 'MAP',
    unit: 'kPa',
    gaugeType: GaugeType.bar,
    defaultRange: GaugeRange(min: 20, max: 110),
    policy: GaugePolicy(
      behavior: GaugeBehavior.centerBest,
      center: 0.5,
      goodBandHalfWidth: 0.22,
    ),
  ),
  DashboardMetricConfig(
    id: 'tps',
    label: 'TPS',
    unit: '%',
    gaugeType: GaugeType.bar,
    defaultRange: GaugeRange(min: 0, max: 100),
    policy: GaugePolicy(behavior: GaugeBehavior.neutral),
  ),
  DashboardMetricConfig(
    id: 'coolant',
    label: 'Temp. motor',
    unit: '°C',
    gaugeType: GaugeType.semi,
    defaultRange: GaugeRange(min: 50, max: 115),
    policy: GaugePolicy(
      behavior: GaugeBehavior.centerBest,
      center: 0.6,
      goodBandHalfWidth: 0.22,
    ),
  ),
  DashboardMetricConfig(
    id: 'iat',
    label: 'Temp. admision',
    unit: '°C',
    gaugeType: GaugeType.bar,
    defaultRange: GaugeRange(min: 0, max: 70),
    policy: GaugePolicy(
      behavior: GaugeBehavior.centerBest,
      center: 0.45,
      goodBandHalfWidth: 0.25,
    ),
  ),
  DashboardMetricConfig(
    id: 'lambda',
    label: 'Lambda',
    unit: 'λ',
    gaugeType: GaugeType.semi,
    defaultRange: GaugeRange(min: 0.75, max: 1.25),
    policy: GaugePolicy(
      behavior: GaugeBehavior.centerBest,
      center: 0.5,
      goodBandHalfWidth: 0.12,
    ),
  ),
  DashboardMetricConfig(
    id: 'battery',
    label: 'Bateria',
    unit: 'V',
    gaugeType: GaugeType.bar,
    defaultRange: GaugeRange(min: 10, max: 15.5),
    policy: GaugePolicy(behavior: GaugeBehavior.lowerWorse),
  ),
  DashboardMetricConfig(
    id: 'inj',
    label: 'Inyeccion',
    unit: 'ms',
    gaugeType: GaugeType.bar,
    defaultRange: GaugeRange(min: 0, max: 12),
    policy: GaugePolicy(behavior: GaugeBehavior.neutral),
  ),
  DashboardMetricConfig(
    id: 'adv',
    label: 'Avance',
    unit: 'deg',
    gaugeType: GaugeType.semi,
    defaultRange: GaugeRange(min: -5, max: 45),
    policy: GaugePolicy(
      behavior: GaugeBehavior.centerBest,
      center: 0.52,
      goodBandHalfWidth: 0.24,
    ),
  ),
];

final dashboardGaugeRangeStorageProvider =
    Provider<DashboardGaugeRangeStorage>((ref) {
  return DashboardGaugeRangeStorage();
});

final dashboardGaugeRangesProvider = StateNotifierProvider<
    DashboardGaugeRangesNotifier, Map<String, GaugeRange>>((ref) {
  final initial = {
    for (final config in dashboardMetricConfigs) config.id: config.defaultRange,
  };

  final storage = ref.watch(dashboardGaugeRangeStorageProvider);
  return DashboardGaugeRangesNotifier(initial: initial, storage: storage);
});

class DashboardGaugeRangesNotifier
    extends StateNotifier<Map<String, GaugeRange>> {
  DashboardGaugeRangesNotifier({
    required Map<String, GaugeRange> initial,
    required DashboardGaugeRangeStorage storage,
  })  : _storage = storage,
        super(initial) {
    _loadPersisted();
  }

  final DashboardGaugeRangeStorage _storage;

  Future<void> _loadPersisted() async {
    final persisted = await _storage.load();
    if (persisted.isEmpty) return;
    state = {...state, ...persisted};
  }

  Future<void> updateRange(String id, GaugeRange range) async {
    state = {...state, id: range};
    await _storage.save(state);
  }

  Future<void> updateRanges(Map<String, GaugeRange> ranges) async {
    state = {...state, ...ranges};
    await _storage.save(state);
  }
}
