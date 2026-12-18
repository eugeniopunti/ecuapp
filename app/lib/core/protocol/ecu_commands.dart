class EcuCommands {
  const EcuCommands._();

  static const errorChecksum = 0x00;

  static const map = 0x01;
  static const mat = 0x02;
  static const tps = 0x03;
  static const engineTemp = 0x04;
  static const rpm = 0x05;
  static const ignitionAdvance = 0x06;
  static const injectionPulse = 0x07;
  static const afrMeasured = 0x08;
  static const idleAfrCorrection = 0x09;
  static const rpmDerivative = 0x0A;

  static const engineTempScale = 0x15;
  static const matScale = 0x16;
  static const mapScale = 0x17;
  static const tpsScale = 0x18;
  static const engineTempOffset = 0x19;
  static const matOffset = 0x1A;
  static const mapOffset = 0x1B;
  static const tpsOffset = 0x1C;

  static const rpmLimit = 0x2E;
  static const mapLimit = 0x2F;
  static const idleRpm = 0x30;
  static const idleKd = 0x31;
  static const idleKp = 0x32;
  static const coilDwell = 0x33;
  static const injectorOpenTime = 0x34;
  static const injectorFlow = 0x35;
  static const turboPwmMultiplier = 0x36;
  static const accelEnrichment = 0x37;
  static const hallErrorCount = 0x38;

  static const tableVe = 0x60;
  static const tableIgnition = 0x61;
  static const tableAfrTarget = 0x62;
  static const tableTurboPwm = 0x63;

  static const burnEeprom = 0xFF;

  static const realtime = [
    map,
    mat,
    tps,
    engineTemp,
    rpm,
    ignitionAdvance,
    injectionPulse,
    afrMeasured,
    idleAfrCorrection,
    rpmDerivative,
  ];

  static const sensorCalibration = [
    engineTempScale,
    matScale,
    mapScale,
    tpsScale,
    engineTempOffset,
    matOffset,
    mapOffset,
    tpsOffset,
  ];

  static const parameters = [
    rpmLimit,
    mapLimit,
    idleRpm,
    idleKd,
    idleKp,
    coilDwell,
    injectorOpenTime,
    injectorFlow,
    turboPwmMultiplier,
    accelEnrichment,
    hallErrorCount,
  ];

  static const tables = [
    tableVe,
    tableIgnition,
    tableAfrTarget,
    tableTurboPwm,
  ];
}
