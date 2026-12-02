import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'app_router.dart';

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
