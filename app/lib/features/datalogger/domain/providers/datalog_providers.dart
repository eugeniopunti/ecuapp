import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/contracts/ecu_serial_contract.dart';
import '../../../../core/models/connection_models.dart';
import '../../../../core/models/telemetry_event.dart';
import '../../../../core/protocol/ecu_commands.dart';
import '../../../../core/services/ecu_device_repository.dart';
import '../../../../shared/providers/repository_providers.dart';
import '../../data/repositories/datalog_repository.dart';
import '../models/datalog_models.dart';

class DatalogState {
  const DatalogState({
    required this.isRecording,
    required this.currentSession,
    required this.recentPoints,
    required this.sessions,
  });

  final bool isRecording;
  final DatalogSession? currentSession;
  final List<DatalogPoint> recentPoints;
  final List<DatalogSession> sessions;

  DatalogState copyWith({
    bool? isRecording,
    DatalogSession? currentSession,
    bool clearCurrentSession = false,
    List<DatalogPoint>? recentPoints,
    List<DatalogSession>? sessions,
  }) {
    return DatalogState(
      isRecording: isRecording ?? this.isRecording,
      currentSession:
          clearCurrentSession ? null : (currentSession ?? this.currentSession),
      recentPoints: recentPoints ?? this.recentPoints,
      sessions: sessions ?? this.sessions,
    );
  }

  static const initial = DatalogState(
    isRecording: false,
    currentSession: null,
    recentPoints: [],
    sessions: [],
  );
}

final datalogRepositoryProvider = Provider<DatalogRepository>((ref) {
  return DatalogRepository();
});

final datalogProvider =
    StateNotifierProvider<DatalogController, DatalogState>((ref) {
  final controller = DatalogController(
    ref.watch(datalogRepositoryProvider),
    ref.watch(ecuDeviceRepositoryProvider),
  );
  ref.onDispose(controller.shutdown);
  return controller;
});

final datalogSessionPointsProvider =
    FutureProvider.family<List<DatalogPoint>, ({int sessionId, int command})>(
        (ref, request) {
  return ref.watch(datalogRepositoryProvider).points(
        request.sessionId,
        command: request.command,
      );
});

class DatalogController extends StateNotifier<DatalogState> {
  DatalogController(this._repository, this._deviceRepository)
      : super(DatalogState.initial) {
    _connectionSubscription =
        _deviceRepository.watchConnection().listen(_onConnection);
    _eventSubscription = _deviceRepository.watchEvents().listen(_onEvent);
    _flushTimer = Timer.periodic(
      const Duration(milliseconds: 250),
      (_) => _flush(),
    );
    refreshSessions();
  }

  final DatalogRepository _repository;
  final EcuDeviceRepository _deviceRepository;
  final List<DatalogPoint> _pending = [];

  StreamSubscription<EcuConnectionInfo>? _connectionSubscription;
  StreamSubscription<TelemetryEvent>? _eventSubscription;
  Timer? _flushTimer;

  Future<void> _onConnection(EcuConnectionInfo info) async {
    if (info.status == EcuConnectionStatus.connected &&
        state.currentSession == null) {
      final session = await _repository.startSession(info);
      state = state.copyWith(
        isRecording: true,
        currentSession: session,
        recentPoints: const [],
      );
      await refreshSessions();
      return;
    }
    if ((info.status == EcuConnectionStatus.disconnected ||
            info.status == EcuConnectionStatus.error) &&
        state.currentSession != null) {
      await _flush();
      await _repository.endSession(state.currentSession!.id);
      state = state.copyWith(
        isRecording: false,
        clearCurrentSession: true,
      );
      await refreshSessions();
    }
  }

  void _onEvent(TelemetryEvent event) {
    final session = state.currentSession;
    if (session == null) return;
    final point = DatalogPoint(
      sessionId: session.id,
      timestamp: event.timestamp,
      sequence: event.sequence,
      command: event.command,
      rawValue: event.rawValue,
      engineeringValue: engineeringValue(event.command, event.rawValue),
      row: event.row,
      column: event.column,
    );
    _pending.add(point);
    if (EcuCommands.realtime.contains(point.command)) {
      final recent = [...state.recentPoints, point];
      final trimmed =
          recent.length > 5000 ? recent.sublist(recent.length - 5000) : recent;
      state = state.copyWith(recentPoints: trimmed);
    }
  }

  Future<void> _flush() async {
    if (_pending.isEmpty) return;
    final batch = List<DatalogPoint>.from(_pending);
    _pending.clear();
    await _repository.insertPoints(batch);
  }

  Future<void> refreshSessions() async {
    state = state.copyWith(sessions: await _repository.sessions());
  }

  Future<void> shutdown() async {
    _flushTimer?.cancel();
    await _flush();
    await _connectionSubscription?.cancel();
    await _eventSubscription?.cancel();
  }

  static double engineeringValue(int command, int raw) {
    return switch (command) {
      EcuCommands.ignitionAdvance => raw / EcuSerialContract.dbtdcScale,
      EcuCommands.afrMeasured => raw / EcuSerialContract.afrsScale,
      EcuCommands.injectionPulse => raw / 1000.0,
      _ => raw.toDouble(),
    };
  }
}
