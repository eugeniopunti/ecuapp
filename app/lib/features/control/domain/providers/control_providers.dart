import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/control_settings.dart';
import '../../../../shared/providers/repository_providers.dart';

final controlSettingsProvider =
    StateNotifierProvider<ControlSettingsNotifier, ControlSettings>((ref) {
  final repo = ref.watch(controlSettingsRepositoryProvider);
  return ControlSettingsNotifier(repo.read(), repo.update);
});

class ControlSettingsNotifier extends StateNotifier<ControlSettings> {
  ControlSettingsNotifier(ControlSettings initial, this._persist) : super(initial);

  final void Function(ControlSettings) _persist;

  void update(ControlSettings next) {
    state = next;
    _persist(next);
  }
}

