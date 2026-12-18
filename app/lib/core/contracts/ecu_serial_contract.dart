class EcuSerialContract {
  static const startByte = 0xAA;

  static const readOpcode = 'r';
  static const writeOpcode = 'w';

  // Realtime telemetry keys used in mainwindow.cpp::timer_service
  static const keyRpm = 'rpm';
  static const keyTps = 'tps';
  static const keyMap = 'map';
  static const keyMat = 'mat';
  static const keyEt = 'et';
  static const keyDbtdc = 'dbtdc';
  static const keyInjt = 'injt';
  static const keyAfrs = 'afrs';

  // Contract scaling from C++ app.
  static const dbtdcScale = 10.0;
  static const afrsScale = 10.0;

  static const tableVeScale = 1000.0;
  static const tableIgnitionScale = 10.0;
  static const tableAfrScale = 10.0;
}
