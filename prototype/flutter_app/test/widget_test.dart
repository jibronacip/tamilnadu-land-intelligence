import 'package:flutter_test/flutter_test.dart';
import 'package:tamilnadu_land_intelligence/main.dart';

void main() {
  testWidgets('overview loads with synthetic case details', (tester) async {
    await tester.pumpWidget(const LandIntelligenceApp());

    expect(find.text('Good morning.'), findsOneWidget);
    expect(find.text('Greenfield residence'), findsOneWidget);
    expect(find.text('DEMO DATA'), findsOneWidget);
    expect(find.text('Evidence at a glance'), findsOneWidget);
  });

  testWidgets('bottom navigation opens evidence review', (tester) async {
    await tester.pumpWidget(const LandIntelligenceApp());

    await tester.tap(find.text('Evidence').last);
    await tester.pumpAndSettle();

    expect(find.text('Extent comparison'), findsOneWidget);
    expect(find.text('Needs your attention'), findsOneWidget);
  });
}
