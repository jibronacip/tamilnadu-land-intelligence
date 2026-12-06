import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tamilnadu_land_intelligence/features/cases/presentation/cases_page.dart';
import 'package:tamilnadu_land_intelligence/features/documents/presentation/case_documents_page.dart';
import 'package:tamilnadu_land_intelligence/features/natham_investigation/presentation/natham_investigation_page.dart';
import 'package:tamilnadu_land_intelligence/l10n/app_localizations.dart';

Widget _testApp(Widget child) {
  return ProviderScope(
    child: MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    ),
  );
}

void main() {
  testWidgets('case workspace explains that Supabase setup is required', (
    tester,
  ) async {
    await tester.pumpWidget(_testApp(const CasesPage()));
    await tester.pumpAndSettle();

    expect(find.text('Sign in to access your cases.'), findsOneWidget);
    expect(
      find.textContaining('Live case access requires Supabase configuration'),
      findsOneWidget,
    );
  });

  testWidgets('Natham workspace does not request case data before sign-in', (
    tester,
  ) async {
    await tester.pumpWidget(
      _testApp(
        const NathamInvestigationPage(
          caseId: 'a6e8c3e1-04e6-49e0-9c4d-1d55d1a4a911',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sign in to access your cases.'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);
  });

  testWidgets(
    'case document workspace stays gated until Supabase is configured',
    (tester) async {
      await tester.pumpWidget(
        _testApp(
          const CaseDocumentsPage(
            caseId: 'a6e8c3e1-04e6-49e0-9c4d-1d55d1a4a911',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Live case access requires Supabase configuration'),
        findsOneWidget,
      );
      expect(find.byType(FloatingActionButton), findsNothing);
    },
  );
}
