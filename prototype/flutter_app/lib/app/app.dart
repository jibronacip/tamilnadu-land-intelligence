import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/settings/presentation/locale_providers.dart';
import '../features/auth/presentation/auth_providers.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import 'app_router.dart';

class LandIntelligenceApp extends ConsumerStatefulWidget {
  const LandIntelligenceApp({super.key});

  @override
  ConsumerState<LandIntelligenceApp> createState() =>
      _LandIntelligenceAppState();
}

class _LandIntelligenceAppState extends ConsumerState<LandIntelligenceApp> {
  @override
  void initState() {
    super.initState();
    unawaited(ref.read(localeControllerProvider.notifier).loadSavedLocale());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(authSessionProvider.notifier).restoreSession());
    });
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeControllerProvider);
    return MaterialApp.router(
      title: 'Nilam · Land Intelligence',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: appRouter,
    );
  }
}
