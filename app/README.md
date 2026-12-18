# ECUlera

Aplicación Flutter para monitorear y configurar una ECU programable para motores de ciclo Otto. Forma parte de un proyecto de tesis y permite trabajar con una ECU simulada o preparar la comunicación con el dispositivo por USB serial y Bluetooth clásico SPP.

## Funcionalidades

- Dashboard de telemetría, indicadores de estado y rangos configurables.
- Visualización de sensores y edición de parámetros de control.
- Mapas de inyección, encendido, AFR objetivo y PWM de turbo, con edición por rangos y vista 3D.
- Perfiles locales, lectura de la configuración activa de la ECU y envío explícito con lectura de verificación.
- Registro de sesiones, gráficos y exportación CSV.
- Conexión de demostración sin hardware, USB OTG y Bluetooth clásico SPP.

La comunicación con una ECU física y los valores de calibración deben validarse con el firmware y el hardware concretos antes de utilizarlos en un motor. El modo Demo utiliza datos simulados.

## Requisitos

- Flutter estable compatible con Flutter 3.38.4 y Dart 3.11 o superiores, según `pubspec.lock`.
- Android Studio, Android SDK y un emulador o dispositivo con depuración USB para Android. El proyecto utiliza Java 17.
- Para Windows: Visual Studio con desarrollo de escritorio con C++ y modo de desarrollador habilitado para enlaces simbólicos de plugins.

Comprobá el entorno con `flutter doctor -v`. La primera compilación necesita internet para descargar dependencias de Flutter, Android y Gradle.

## Clonar y ejecutar

```bash
git clone https://github.com/eugeniopunti/ecuapp.git
cd ecuapp/app
flutter pub get
flutter devices
flutter run -d <id-del-dispositivo>
```

Para Android, iniciá un emulador desde Android Studio y usá el identificador mostrado por `flutter devices`. Para Windows, ejecutá `flutter run -d windows`.

Para probar sin ECU, abrí **Conexión**, elegí **Demo**, buscá el dispositivo simulado y conectate. Luego abrí el dashboard o los logs.

## Pruebas y compilación

Desde `app/`:

```bash
flutter analyze
flutter test
flutter build apk --debug
```

El APK se genera en `build/app/outputs/flutter-apk/app-debug.apk`. Para instalarlo en un dispositivo conectado por ADB:

```bash
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

`flutter build apk --release` genera un APK de release, pero actualmente lo firma con claves de depuración. Antes de distribuir una versión de producción hay que configurar una clave propia y reemplazar el identificador provisional `com.example.app_ecu`.

## Comunicación

La interfaz ofrece USB serial, Bluetooth clásico RFCOMM/SPP y Demo. USB usa inicialmente 115200 baudios, 8 bits de datos, sin paridad y un bit de parada. USB necesita Android con USB Host/OTG; Bluetooth requiere los permisos solicitados y un dispositivo SPP compatible. BLE no está implementado.

La aplicación solicita la configuración al conectarse. La edición de perfiles ocurre localmente; el envío a la ECU requiere una acción explícita. El dashboard actualiza su visualización a intervalos de 250 ms y el datalog se almacena en SQLite.

## Estructura

```text
ecuapp/
├── .github/workflows/    Integración continua
└── app/
    ├── lib/app/          Tema y navegación
    ├── lib/core/         Modelos, protocolo y contratos compartidos
    ├── lib/features/     Dashboard, conexión, mapas, perfiles y logs
    ├── lib/shared/       Componentes y proveedores compartidos
    ├── test/             Pruebas unitarias y de widgets
    ├── android/          Proyecto Android
    └── Docs/             Informe de tesis y fuentes LaTeX
```

El objetivo principal es Android. Los directorios de otras plataformas forman parte del proyecto Flutter; la disponibilidad de sus plugins y funciones de hardware depende de cada plataforma.
