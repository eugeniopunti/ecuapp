import '../../../../core/models/calibration_map.dart';
import '../../../../core/models/control_settings.dart';

class EcuProfile {
  const EcuProfile({
    required this.id,
    required this.name,
    required this.description,
    required this.isSentToEcu,
    required this.sentToEcuAt,
    required this.controlSettings,
    required this.injectionMap,
    required this.ignitionMap,
    required this.afrMap,
    required this.turboPwmMap,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String? description;
  final bool isSentToEcu;
  final DateTime? sentToEcuAt;
  final ControlSettings controlSettings;
  final CalibrationMap injectionMap;
  final CalibrationMap ignitionMap;
  final CalibrationMap afrMap;
  final CalibrationMap turboPwmMap;
  final DateTime updatedAt;

  EcuProfile copyWith({
    String? id,
    String? name,
    String? description,
    bool clearDescription = false,
    bool? isSentToEcu,
    bool clearSentToEcu = false,
    DateTime? sentToEcuAt,
    bool clearSentToEcuAt = false,
    ControlSettings? controlSettings,
    CalibrationMap? injectionMap,
    CalibrationMap? ignitionMap,
    CalibrationMap? afrMap,
    CalibrationMap? turboPwmMap,
    DateTime? updatedAt,
  }) {
    return EcuProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      description: clearDescription ? null : (description ?? this.description),
      isSentToEcu: clearSentToEcu ? false : (isSentToEcu ?? this.isSentToEcu),
      sentToEcuAt: clearSentToEcuAt ? null : (sentToEcuAt ?? this.sentToEcuAt),
      controlSettings: controlSettings ?? this.controlSettings,
      injectionMap: injectionMap ?? this.injectionMap,
      ignitionMap: ignitionMap ?? this.ignitionMap,
      afrMap: afrMap ?? this.afrMap,
      turboPwmMap: turboPwmMap ?? this.turboPwmMap,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'schemaVersion': 2,
      'id': id,
      'name': name,
      'description': description,
      'isSentToEcu': isSentToEcu,
      'sentToEcuAt': sentToEcuAt?.toIso8601String(),
      'controlSettings': controlSettings.toJson(),
      'injectionMap': injectionMap.toJson(),
      'ignitionMap': ignitionMap.toJson(),
      'afrMap': afrMap.toJson(),
      'turboPwmMap': turboPwmMap.toJson(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory EcuProfile.fromJson(Map<String, dynamic> json) {
    final updatedAtRaw = json['updatedAt'];
    final updatedAt =
        updatedAtRaw is String ? DateTime.tryParse(updatedAtRaw) : null;

    return EcuProfile(
      id: (json['id'] as String?) ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      name: (json['name'] as String?) ?? 'Perfil',
      description: json['description'] as String?,
      isSentToEcu: json['isSentToEcu'] as bool? ?? false,
      sentToEcuAt: (json['sentToEcuAt'] as String?) == null
          ? null
          : DateTime.tryParse(json['sentToEcuAt'] as String),
      controlSettings: ControlSettings.fromJson(
        (json['controlSettings'] as Map?)?.cast<String, dynamic>() ?? {},
      ),
      injectionMap: CalibrationMap.fromJson(
        (json['injectionMap'] as Map?)?.cast<String, dynamic>() ?? {},
      ),
      ignitionMap: CalibrationMap.fromJson(
        (json['ignitionMap'] as Map?)?.cast<String, dynamic>() ?? {},
      ),
      afrMap: CalibrationMap.fromJson(
        (json['afrMap'] as Map?)?.cast<String, dynamic>() ?? {},
      ),
      turboPwmMap: CalibrationMap.fromJson(
        (json['turboPwmMap'] as Map?)?.cast<String, dynamic>() ?? {},
      ),
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }
}
