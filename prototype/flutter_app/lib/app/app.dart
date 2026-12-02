import 'package:flutter/material.dart';

import 'app_router.dart';
import '../theme/app_theme.dart';

class LandIntelligenceApp extends StatelessWidget {
  const LandIntelligenceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Nilam · Land Intelligence',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: appRouter,
    );
  }
}
