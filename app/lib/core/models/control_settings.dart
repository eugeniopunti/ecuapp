class ControlSettings {
  const ControlSettings({
    required this.engineTempScale,
    required this.matScale,
    required this.mapScale,
    required this.tpsScale,
    required this.engineTempOffset,
    required this.matOffset,
    required this.mapOffset,
    required this.tpsOffset,
    required this.rpmLimit,
    required this.mapLimit,
    required this.idleRpm,
    required this.idleKd,
    required this.idleKp,
    required this.coilDwell,
    required this.injectorOpenTime,
    required this.injectorFlow,
    required this.turboPwmMultiplier,
    required this.accelEnrichment,
  });

  final int engineTempScale;
  final int matScale;
  final int mapScale;
  final int tpsScale;
  final int engineTempOffset;
  final int matOffset;
  final int mapOffset;
  final int tpsOffset;
  final int rpmLimit;
  final int mapLimit;
  final int idleRpm;
  final int idleKd;
  final int idleKp;
  final int coilDwell;
  final int injectorOpenTime;
  final int injectorFlow;
  final int turboPwmMultiplier;
  final int accelEnrichment;

  ControlSettings copyWith({
    int? engineTempScale,
    int? matScale,
    int? mapScale,
    int? tpsScale,
    int? engineTempOffset,
    int? matOffset,
    int? mapOffset,
    int? tpsOffset,
    int? rpmLimit,
    int? mapLimit,
    int? idleRpm,
    int? idleKd,
    int? idleKp,
    int? coilDwell,
    int? injectorOpenTime,
    int? injectorFlow,
    int? turboPwmMultiplier,
    int? accelEnrichment,
  }) {
    return ControlSettings(
      engineTempScale: engineTempScale ?? this.engineTempScale,
      matScale: matScale ?? this.matScale,
      mapScale: mapScale ?? this.mapScale,
      tpsScale: tpsScale ?? this.tpsScale,
      engineTempOffset: engineTempOffset ?? this.engineTempOffset,
      matOffset: matOffset ?? this.matOffset,
      mapOffset: mapOffset ?? this.mapOffset,
      tpsOffset: tpsOffset ?? this.tpsOffset,
      rpmLimit: rpmLimit ?? this.rpmLimit,
      mapLimit: mapLimit ?? this.mapLimit,
      idleRpm: idleRpm ?? this.idleRpm,
      idleKd: idleKd ?? this.idleKd,
      idleKp: idleKp ?? this.idleKp,
      coilDwell: coilDwell ?? this.coilDwell,
      injectorOpenTime: injectorOpenTime ?? this.injectorOpenTime,
      injectorFlow: injectorFlow ?? this.injectorFlow,
      turboPwmMultiplier: turboPwmMultiplier ?? this.turboPwmMultiplier,
      accelEnrichment: accelEnrichment ?? this.accelEnrichment,
    );
  }

  Map<String, int> toJson() {
    return {
      'engineTempScale': engineTempScale,
      'matScale': matScale,
      'mapScale': mapScale,
      'tpsScale': tpsScale,
      'engineTempOffset': engineTempOffset,
      'matOffset': matOffset,
      'mapOffset': mapOffset,
      'tpsOffset': tpsOffset,
      'rpmLimit': rpmLimit,
      'mapLimit': mapLimit,
      'idleRpm': idleRpm,
      'idleKd': idleKd,
      'idleKp': idleKp,
      'coilDwell': coilDwell,
      'injectorOpenTime': injectorOpenTime,
      'injectorFlow': injectorFlow,
      'turboPwmMultiplier': turboPwmMultiplier,
      'accelEnrichment': accelEnrichment,
    };
  }

  factory ControlSettings.fromJson(Map<String, dynamic> json) {
    int read(String key, int fallback, {String? legacyKey}) {
      final value = json[key] ?? (legacyKey == null ? null : json[legacyKey]);
      return value is num ? value.round() : fallback;
    }

    return ControlSettings(
      engineTempScale: read('engineTempScale', initial.engineTempScale),
      matScale: read('matScale', initial.matScale),
      mapScale: read('mapScale', initial.mapScale),
      tpsScale: read('tpsScale', initial.tpsScale),
      engineTempOffset: read('engineTempOffset', initial.engineTempOffset),
      matOffset: read('matOffset', initial.matOffset),
      mapOffset: read('mapOffset', initial.mapOffset),
      tpsOffset: read('tpsOffset', initial.tpsOffset),
      rpmLimit: read('rpmLimit', initial.rpmLimit, legacyKey: 'rpmCut'),
      mapLimit: read('mapLimit', initial.mapLimit),
      idleRpm: read('idleRpm', initial.idleRpm, legacyKey: 'targetIdleRpm'),
      idleKd: read('idleKd', initial.idleKd),
      idleKp: read('idleKp', initial.idleKp),
      coilDwell: read('coilDwell', initial.coilDwell),
      injectorOpenTime: read('injectorOpenTime', initial.injectorOpenTime),
      injectorFlow: read('injectorFlow', initial.injectorFlow),
      turboPwmMultiplier:
          read('turboPwmMultiplier', initial.turboPwmMultiplier),
      accelEnrichment: read(
        'accelEnrichment',
        initial.accelEnrichment,
        legacyKey: 'accelEnrichmentPercent',
      ),
    );
  }

  static const initial = ControlSettings(
    engineTempScale: 1000,
    matScale: 1000,
    mapScale: 1000,
    tpsScale: 1000,
    engineTempOffset: 0,
    matOffset: 0,
    mapOffset: 0,
    tpsOffset: 0,
    rpmLimit: 6800,
    mapLimit: 180,
    idleRpm: 900,
    idleKd: 12,
    idleKp: 25,
    coilDwell: 3,
    injectorOpenTime: 900,
    injectorFlow: 220,
    turboPwmMultiplier: 100,
    accelEnrichment: 8,
  );
}
