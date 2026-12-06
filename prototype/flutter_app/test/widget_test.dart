import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tamilnadu_land_intelligence/app/app.dart';
import 'package:tamilnadu_land_intelligence/app/app_router.dart';
import 'package:tamilnadu_land_intelligence/features/auth/data/supabase_auth_service.dart';
import 'package:tamilnadu_land_intelligence/features/auth/presentation/auth_providers.dart';
import 'package:tamilnadu_land_intelligence/features/documents/domain/document_artifact.dart';
import 'package:tamilnadu_land_intelligence/features/documents/domain/document_import_repository.dart';
import 'package:tamilnadu_land_intelligence/features/documents/presentation/document_import_providers.dart';
import 'package:tamilnadu_land_intelligence/features/settings/data/locale_repository.dart';
import 'package:tamilnadu_land_intelligence/features/settings/presentation/locale_providers.dart';

class _FakeLocaleRepository implements LocaleRepository {
  _FakeLocaleRepository(this.savedLocale);

  final Locale? savedLocale;

  @override
  Future<Locale?> loadLocale() async => savedLocale;

  @override
  Future<void> saveLocale(Locale? locale) async {}
}

class _ConfiguredSignedOutAuthService extends SupabaseAuthService {
  _ConfiguredSignedOutAuthService()
    : super(
        config: const SupabaseAuthConfig(
          url: 'https://pilot.example.supabase.co',
          publishableKey: 'sb_publishable_test_key',
        ),
      );

  @override
  bool get hasSession => false;

  @override
  Stream<SupabaseAuthEvent> get authStateChanges =>
      const Stream<SupabaseAuthEvent>.empty();
}

class _FakeArtifactRepository implements DocumentArtifactRepository {
  @override
  Future<List<DocumentArtifact>> getAll() async => const [];

  @override
  Future<DocumentArtifact> importFile({
    required String caseId,
    required DocumentImportSource source,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<String> getOriginalPath(String artifactId) {
    throw UnimplementedError();
  }

  @override
  Future<void> delete(String artifactId) async {}
}

Widget _app({Locale? savedLocale}) {
  return ProviderScope(
    overrides: [
      localeRepositoryProvider.overrideWithValue(
        _FakeLocaleRepository(savedLocale),
      ),
      documentArtifactRepositoryProvider.overrideWithValue(
        _FakeArtifactRepository(),
      ),
    ],
    child: const LandIntelligenceApp(),
  );
}

void main() {
  testWidgets('configured pilot requires sign-in before workspace access', (
    tester,
  ) async {
    appRouter.go('/overview');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          supabaseAuthServiceProvider.overrideWithValue(
            _ConfiguredSignedOutAuthService(),
          ),
          localeRepositoryProvider.overrideWithValue(
            _FakeLocaleRepository(null),
          ),
          documentArtifactRepositoryProvider.overrideWithValue(
            _FakeArtifactRepository(),
          ),
        ],
        child: const LandIntelligenceApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome to Nilam'), findsOneWidget);
    expect(find.text('Sign in or create account'), findsOneWidget);
    expect(find.text('Good morning.'), findsNothing);

    await tester.tap(find.text('Sign in or create account'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsWidgets);
    expect(find.text('Create a new account'), findsOneWidget);
  });

  testWidgets('overview loads with synthetic case details', (tester) async {
    appRouter.go('/overview');
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text('Good morning.'), findsOneWidget);
    expect(find.text('Greenfield residence'), findsOneWidget);
    expect(find.text('DEMO DATA'), findsOneWidget);
    expect(find.text('Evidence at a glance'), findsOneWidget);
  });

  testWidgets('bottom navigation opens evidence review', (tester) async {
    appRouter.go('/overview');
    await tester.pumpWidget(_app());

    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Evidence').last);
    await tester.pumpAndSettle();

    expect(find.text('Live document comparison'), findsOneWidget);
    expect(find.text('Needs your attention'), findsOneWidget);
  });

  testWidgets('direct document route opens the document workspace', (
    tester,
  ) async {
    appRouter.go('/documents');
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text('Documents'), findsWidgets);
    expect(find.text('Your case documents'), findsOneWidget);
    expect(find.text('Sign in to manage case documents'), findsOneWidget);
    expect(find.text('Uploaded records'), findsOneWidget);
    expect(find.text('Encumbrance Certificate'), findsOneWidget);
  });

  testWidgets('saved Tamil locale localizes primary navigation', (
    tester,
  ) async {
    appRouter.go('/overview');
    await tester.pumpWidget(_app(savedLocale: const Locale('ta')));
    await tester.pumpAndSettle();

    expect(find.text('கண்ணோட்டம்'), findsOneWidget);
    expect(find.text('மாதிரி தரவு'), findsOneWidget);
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expect(find.text('ஆதாரங்கள்'), findsOneWidget);
  });
  testWidgets('official source library searches and displays scope cautions', (
    tester,
  ) async {
    appRouter.go('/sources');
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text('Official source library'), findsOneWidget);
    expect(find.text('Tamil Nadu land e-Services'), findsOneWidget);
    expect(find.text('Scope and caution'), findsWidgets);

    await tester.enterText(find.byType(TextField), 'REV-501');
    await tester.pumpAndSettle();

    expect(find.text('e-Sevai land service catalogue'), findsOneWidget);
    expect(find.text('Tamil Nadu land e-Services'), findsNothing);
    expect(
      find.textContaining('Catalogue entries do not confirm eligibility'),
      findsOneWidget,
    );
  });

  testWidgets('Tamil source library localizes source metadata', (tester) async {
    appRouter.go('/sources');
    await tester.pumpWidget(_app(savedLocale: const Locale('ta')));
    await tester.pumpAndSettle();

    expect(find.text('அதிகாரப்பூர்வ ஆதார நூலகம்'), findsOneWidget);
    expect(find.text('தமிழ்நாடு நிலம் மின் சேவைகள்'), findsOneWidget);
    expect(find.text('வரம்பும் கவனிக்க வேண்டியதும்'), findsWidgets);
  });

  testWidgets('Tamil workspace handles narrow width and large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    tester.view.platformDispatcher.textScaleFactorTestValue = 1.8;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.platformDispatcher.clearTextScaleFactorTestValue);

    appRouter.go('/documents');
    await tester.pumpWidget(_app(savedLocale: const Locale('ta')));
    await tester.pumpAndSettle();

    expect(find.text('ஆவணங்கள்'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
