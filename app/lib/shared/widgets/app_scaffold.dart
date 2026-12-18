import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/datalogger/domain/providers/datalog_providers.dart';

class AppScaffold extends ConsumerWidget {
  const AppScaffold({
    super.key,
    required this.child,
    required this.location,
  });

  final Widget child;
  final String location;

  static const _items = <({String label, IconData icon, String path})>[
    (label: 'Dashboard', icon: Icons.speed_rounded, path: '/'),
    (label: 'Sensores', icon: Icons.sensors_rounded, path: '/sensors'),
    (label: 'Control', icon: Icons.tune_rounded, path: '/control'),
    (label: 'Perfiles', icon: Icons.library_books_rounded, path: '/profiles'),
    (label: 'Mapas', icon: Icons.grid_on_rounded, path: '/maps'),
    (label: 'Logs', icon: Icons.multiline_chart_rounded, path: '/logs'),
    (label: 'Conexion', icon: Icons.usb_rounded, path: '/connection'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(datalogProvider);
    final width = MediaQuery.sizeOf(context).width;
    final isCompact = width < 1000;
    final useDrawerNavigation = width < 720;
    final selectedIndex = _selectedIndex(location);
    final isDashboard = location == '/';

    return Scaffold(
      drawer: useDrawerNavigation
          ? Drawer(
              child: SafeArea(
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  children: [
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 12, 16, 16),
                      child: Text(
                        'ECUlera',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    ...List.generate(_items.length, (index) {
                      final item = _items[index];
                      return ListTile(
                        leading: Icon(item.icon),
                        title: Text(item.label),
                        selected: index == selectedIndex,
                        onTap: () {
                          Navigator.of(context).pop();
                          context.go(item.path);
                        },
                      );
                    }),
                  ],
                ),
              ),
            )
          : null,
      appBar: isDashboard
          ? null
          : AppBar(
              title: const Text('ECUlera - Monitor y Control'),
              centerTitle: false,
            ),
      body: SafeArea(
        top: isDashboard,
        bottom: isDashboard,
        child: Row(
          children: [
            if (!isCompact)
              NavigationRail(
                selectedIndex: selectedIndex,
                onDestinationSelected: (index) =>
                    context.go(_items[index].path),
                destinations: _items
                    .map(
                      (item) => NavigationRailDestination(
                        icon: Icon(item.icon),
                        label: Text(item.label),
                      ),
                    )
                    .toList(),
              ),
            Expanded(
              child: isDashboard
                  ? Stack(
                      children: [
                        Positioned.fill(child: child),
                        if (useDrawerNavigation)
                          Positioned(
                            top: 3,
                            left: 6,
                            child: Builder(
                              builder: (context) => Material(
                                color: const Color(0xFF222A31),
                                child: IconButton(
                                  key: const Key(
                                    'dashboard-navigation-button',
                                  ),
                                  tooltip: 'Abrir navegacion',
                                  onPressed: () =>
                                      Scaffold.of(context).openDrawer(),
                                  icon: const Icon(Icons.menu_rounded),
                                  visualDensity: VisualDensity.compact,
                                  constraints: const BoxConstraints.tightFor(
                                    width: 42,
                                    height: 40,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    )
                  : Padding(
                      padding: EdgeInsets.all(
                        useDrawerNavigation ? 12 : 16,
                      ),
                      child: child,
                    ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: isCompact && !useDrawerNavigation
          ? NavigationBar(
              selectedIndex: selectedIndex,
              onDestinationSelected: (index) => context.go(_items[index].path),
              destinations: _items
                  .map(
                    (item) => NavigationDestination(
                      icon: Icon(item.icon),
                      label: item.label,
                    ),
                  )
                  .toList(),
            )
          : null,
    );
  }

  int _selectedIndex(String location) {
    if (location.startsWith('/sensors')) return 1;
    if (location.startsWith('/control')) return 2;
    if (location.startsWith('/profiles')) return 3;
    if (location.startsWith('/maps')) return 4;
    if (location.startsWith('/logs')) return 5;
    if (location.startsWith('/connection')) return 6;
    return 0;
  }
}
