import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/calibration_map.dart';
import '../../../../shared/providers/repository_providers.dart';

class MapsState {
  const MapsState({
    required this.injectionMap,
    required this.ignitionMap,
    required this.afrMap,
    required this.turboPwmMap,
  });

  final CalibrationMap injectionMap;
  final CalibrationMap ignitionMap;
  final CalibrationMap afrMap;
  final CalibrationMap turboPwmMap;

  MapsState copyWith({
    CalibrationMap? injectionMap,
    CalibrationMap? ignitionMap,
    CalibrationMap? afrMap,
    CalibrationMap? turboPwmMap,
  }) {
    return MapsState(
      injectionMap: injectionMap ?? this.injectionMap,
      ignitionMap: ignitionMap ?? this.ignitionMap,
      afrMap: afrMap ?? this.afrMap,
      turboPwmMap: turboPwmMap ?? this.turboPwmMap,
    );
  }
}

final mapsProvider = StateNotifierProvider<MapsNotifier, MapsState>((ref) {
  final repo = ref.watch(mapsRepositoryProvider);
  return MapsNotifier(
    MapsState(
      injectionMap: repo.injectionMap,
      ignitionMap: repo.ignitionMap,
      afrMap: repo.afrMap,
      turboPwmMap: repo.turboPwmMap,
    ),
    persist: (state) {
      repo.injectionMap = state.injectionMap;
      repo.ignitionMap = state.ignitionMap;
      repo.afrMap = state.afrMap;
      repo.turboPwmMap = state.turboPwmMap;
    },
  );
});

class MapsNotifier extends StateNotifier<MapsState> {
  MapsNotifier(super.state, {required this.persist});

  final void Function(MapsState state) persist;

  void updateInjectionCell(int row, int column, double value) {
    updateInjectionMap(state.injectionMap.updateCell(row, column, value));
  }

  void updateIgnitionCell(int row, int column, double value) {
    updateIgnitionMap(state.ignitionMap.updateCell(row, column, value));
  }

  void updateInjectionMap(CalibrationMap map) {
    state = state.copyWith(injectionMap: map);
    persist(state);
  }

  void updateIgnitionMap(CalibrationMap map) {
    state = state.copyWith(ignitionMap: map);
    persist(state);
  }

  void updateAfrMap(CalibrationMap map) {
    state = state.copyWith(afrMap: map);
    persist(state);
  }

  void updateTurboPwmMap(CalibrationMap map) {
    state = state.copyWith(turboPwmMap: map);
    persist(state);
  }

  void replaceAll({
    required CalibrationMap injectionMap,
    required CalibrationMap ignitionMap,
    required CalibrationMap afrMap,
    required CalibrationMap turboPwmMap,
  }) {
    state = MapsState(
      injectionMap: injectionMap,
      ignitionMap: ignitionMap,
      afrMap: afrMap,
      turboPwmMap: turboPwmMap,
    );
    persist(state);
  }
}
