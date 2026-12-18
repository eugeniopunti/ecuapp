import 'package:go_router/go_router.dart';

import '../features/connection/presentation/pages/connection_page.dart';
import '../features/control/presentation/pages/control_page.dart';
import '../features/dashboard/presentation/pages/dashboard_page.dart';
import '../features/datalogger/presentation/pages/logs_page.dart';
import '../features/maps/presentation/pages/maps_page.dart';
import '../features/profiles/presentation/pages/profiles_page.dart';
import '../features/sensors/presentation/pages/sensors_page.dart';
import '../shared/widgets/app_scaffold.dart';

final appRouter = GoRouter(
  routes: [
    ShellRoute(
      builder: (context, state, child) {
        return AppScaffold(location: state.uri.path, child: child);
      },
      routes: [
        GoRoute(path: '/', builder: (context, state) => const DashboardPage()),
        GoRoute(
            path: '/sensors', builder: (context, state) => const SensorsPage()),
        GoRoute(
            path: '/control', builder: (context, state) => const ControlPage()),
        GoRoute(
            path: '/profiles',
            builder: (context, state) => const ProfilesPage()),
        GoRoute(path: '/maps', builder: (context, state) => const MapsPage()),
        GoRoute(path: '/logs', builder: (context, state) => const LogsPage()),
        GoRoute(
            path: '/connection',
            builder: (context, state) => const ConnectionPage()),
      ],
    ),
  ],
);
