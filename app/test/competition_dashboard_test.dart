import 'package:app_ecu/core/models/connection_models.dart';
import 'package:app_ecu/core/models/engine_telemetry.dart';
import 'package:app_ecu/features/dashboard/data/repositories/dashboard_gauge_range_storage.dart';
import 'package:app_ecu/features/dashboard/domain/providers/dashboard_gauge_providers.dart';
import 'package:app_ecu/features/dashboard/domain/providers/dashboard_metric_config.dart';
import 'package:app_ecu/features/dashboard/presentation/widgets/competition_dashboard.dart';
import 'package:app_ecu/features/dashboard/presentation/widgets/dashboard_range_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CompetitionDashboard', () {
    for (final size in const [
      Size(320, 568),
      Size(360, 800),
      Size(800, 360),
      Size(1024, 768),
      Size(1440, 900),
    ]) {
      testWidgets('renderiza sin overflow en ${size.width}x${size.height}',
          (tester) async {
        await _setSurface(tester, size);
        await tester.pumpWidget(_dashboard());
        await tester.pump();

        expect(find.byKey(const Key('competition-dashboard')), findsOneWidget);
        expect(find.byKey(const Key('rpm-value')), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('muestra shift-light y alarma segun los valores',
        (tester) async {
      await _setSurface(tester, const Size(800, 480));
      final telemetry = EngineTelemetry.initial().copyWith(
        rpm: 4900,
        lambda: 1.4,
      );

      await tester.pumpWidget(_dashboard(telemetry: telemetry));
      await tester.pump();

      expect(find.bySemanticsLabel('Shift-light 7 de 10'), findsOneWidget);
      expect(
        find.byKey(const Key('metric-lambda-alarm')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('DashboardRangeEditor', () {
    testWidgets('valida limites y devuelve todos los rangos', (tester) async {
      await _setSurface(tester, const Size(360, 720));
      Map<String, GaugeRange>? saved;
      final configs = dashboardMetricConfigs
          .where((config) => config.id == 'rpm' || config.id == 'map')
          .toList();

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: Scaffold(
            body: DashboardRangeEditor(
              configs: configs,
              ranges: _defaultRanges,
              onSave: (value) => saved = value,
            ),
          ),
        ),
      );

      await tester.enterText(
        find.byKey(const Key('range-rpm-min')),
        '8000',
      );
      await tester.enterText(
        find.byKey(const Key('range-rpm-max')),
        '7000',
      );
      await tester.tap(find.byKey(const Key('save-dashboard-ranges')));
      await tester.pump();

      expect(find.text('Debe ser mayor'), findsOneWidget);
      expect(saved, isNull);

      await tester.enterText(
        find.byKey(const Key('range-rpm-min')),
        '700',
      );
      await tester.enterText(
        find.byKey(const Key('range-rpm-max')),
        '8000',
      );
      await tester.tap(find.byKey(const Key('save-dashboard-ranges')));
      await tester.pump();

      expect(saved, isNotNull);
      expect(saved!['rpm']!.min, 700);
      expect(saved!['rpm']!.max, 8000);
      expect(saved!['map'], isNotNull);
      expect(tester.takeException(), isNull);
    });

    test('persiste una actualizacion atomica de rangos', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = DashboardGaugeRangeStorage();
      final notifier = DashboardGaugeRangesNotifier(
        initial: _defaultRanges,
        storage: storage,
      );

      await notifier.updateRanges({
        'rpm': const GaugeRange(min: 600, max: 8200),
        'map': const GaugeRange(min: 15, max: 130),
      });
      final persisted = await storage.load();

      expect(persisted['rpm']!.min, 600);
      expect(persisted['rpm']!.max, 8200);
      expect(persisted['map']!.min, 15);
      expect(persisted['map']!.max, 130);
      notifier.dispose();
    });
  });
}

Map<String, GaugeRange> get _defaultRanges => {
      for (final config in dashboardMetricConfigs)
        config.id: config.defaultRange,
    };

Widget _dashboard({EngineTelemetry? telemetry}) {
  return MaterialApp(
    theme: ThemeData.dark(useMaterial3: true),
    home: Scaffold(
      body: CompetitionDashboard(
        telemetry: telemetry ?? EngineTelemetry.initial(),
        ranges: _defaultRanges,
        connection: const EcuConnectionInfo(
          status: EcuConnectionStatus.connected,
          type: ConnectionType.mock,
          device: EcuConnectionDevice(
            id: 'mock',
            name: 'ECU simulada',
            type: ConnectionType.mock,
          ),
        ),
        isSyncing: false,
        isRecording: true,
        rpmLimit: 7000,
        idleRpm: 900,
        profileName: 'Pista 01',
        reserveMenuSpace: false,
        onEditRanges: () {},
      ),
    ),
  );
}

Future<void> _setSurface(WidgetTester tester, Size size) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
