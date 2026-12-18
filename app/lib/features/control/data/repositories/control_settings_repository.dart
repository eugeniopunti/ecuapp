import '../../../../core/models/control_settings.dart';

class ControlSettingsRepository {
  ControlSettings _current = ControlSettings.initial;

  ControlSettings read() => _current;

  void update(ControlSettings next) {
    _current = next;
  }
}

