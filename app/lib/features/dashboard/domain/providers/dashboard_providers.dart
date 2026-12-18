import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/engine_telemetry.dart';
import '../../../../shared/providers/repository_providers.dart';

final telemetryStreamProvider = StreamProvider<EngineTelemetry>((ref) {
  final repo = ref.watch(telemetryRepositoryProvider);
  return _sampleLatest(
    repo.watchTelemetry(),
    const Duration(milliseconds: 250),
  );
});

final currentTelemetryProvider = Provider<EngineTelemetry>((ref) {
  return ref.watch(telemetryStreamProvider).maybeWhen(
        data: (value) => value,
        orElse: EngineTelemetry.initial,
      );
});

Stream<EngineTelemetry> _sampleLatest(
  Stream<EngineTelemetry> source,
  Duration interval,
) {
  late StreamController<EngineTelemetry> controller;
  StreamSubscription<EngineTelemetry>? subscription;
  Timer? timer;
  EngineTelemetry? latest;

  controller = StreamController<EngineTelemetry>(
    onListen: () {
      subscription = source.listen(
        (value) => latest = value,
        onError: controller.addError,
        onDone: () {
          final value = latest;
          if (value != null) controller.add(value);
          controller.close();
        },
      );
      timer = Timer.periodic(interval, (_) {
        final value = latest;
        if (value != null) {
          latest = null;
          controller.add(value);
        }
      });
    },
    onCancel: () async {
      timer?.cancel();
      await subscription?.cancel();
    },
  );
  return controller.stream;
}
