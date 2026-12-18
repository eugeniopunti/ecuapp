class EcuRealtimeRaw {
  const EcuRealtimeRaw({
    required this.rpm,
    required this.tps,
    required this.map,
    required this.mat,
    required this.et,
    required this.dbtdc,
    required this.injt,
    required this.afrs,
  });

  final int rpm;
  final int tps;
  final int map;
  final int mat;
  final int et;
  final int dbtdc;
  final int injt;
  final int afrs;
}

abstract class EcuRealtimeSource {
  Future<EcuRealtimeRaw> readRealtime();
}
