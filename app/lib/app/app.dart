import 'package:flutter/material.dart';

import 'app_router.dart';
import 'app_theme.dart';

class EcuApp extends StatelessWidget {
  const EcuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'ECUlera',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      routerConfig: appRouter,
    );
  }
}

