import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tamilnadu_land_intelligence/app/app.dart';
import 'package:tamilnadu_land_intelligence/app/app_router.dart';

void main() {
  testWidgets('overview loads with synthetic case details', (tester) async {
    appRouter.go('/overview');
    await tester.pumpWidget(
      const ProviderScope(child: LandIntelligenceApp()),
    );

    expect(find.text('Good morning.'), findsOneWidget);
    expect(find.text('Greenfield residence'), findsOneWidget);
    expect(find.text('DEMO DATA'), findsOneWidget);
    expect(find.text('Evidence at a glance'), findsOneWidget);
  });

  testWidgets('bottom navigation opens evidence review', (tester) async {
    appRouter.go('/overview');
    await tester.pumpWidget(
      const ProviderScope(child: LandIntelligenceApp()),
    );

    await tester.tap(find.text('Evidence').last);
    await tester.pumpAndSettle();

    expect(find.text('Extent comparison'), findsOneWidget);
    expect(find.text('Needs your attention'), findsOneWidget);
  });

  testWidgets('direct document route opens the document workspace',
      (tester) async {
    appRouter.go('/documents');
    await tester.pumpWidget(
      const ProviderScope(child: LandIntelligenceApp()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Documents'), findsOneWidget);
    expect(find.text('Uploaded records'), findsOneWidget);
    expect(find.text('Encumbrance Certificate'), findsOneWidget);
  });
}
