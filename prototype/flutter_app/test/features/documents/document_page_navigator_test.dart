import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tamilnadu_land_intelligence/features/documents/presentation/document_page_navigator.dart';

Widget _app({
  required List<int> pages,
  required int index,
  required ValueChanged<int> onChanged,
}) => MaterialApp(
  home: Scaffold(
    body: DocumentPageNavigator(
      pageNumbers: pages,
      currentIndex: index,
      pageLabel: 'Page',
      previousPageLabel: 'Previous page',
      nextPageLabel: 'Next page',
      onChanged: onChanged,
    ),
  ),
);

void main() {
  testWidgets('shows the current page and disables previous at the start', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(pages: [1, 2, 3], index: 0, onChanged: (_) {}),
    );
    expect(find.text('Page 1'), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(
            find
                .ancestor(
                  of: find.byIcon(Icons.chevron_left),
                  matching: find.byType(IconButton),
                )
                .first,
          )
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<IconButton>(
            find
                .ancestor(
                  of: find.byIcon(Icons.chevron_right),
                  matching: find.byType(IconButton),
                )
                .first,
          )
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('next button reports the following page index', (tester) async {
    int? selected;
    await tester.pumpWidget(
      _app(pages: [1, 2, 3], index: 0, onChanged: (value) => selected = value),
    );
    await tester.tap(find.byTooltip('Next page'));
    expect(selected, 1);
  });

  testWidgets('dropdown selection reports the matching page index', (
    tester,
  ) async {
    int? selected;
    await tester.pumpWidget(
      _app(pages: [1, 3, 7], index: 0, onChanged: (value) => selected = value),
    );
    await tester.tap(find.text('Page 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Page 7').last);
    expect(selected, 2);
  });

  testWidgets('renders nothing for an empty or invalid page sequence', (
    tester,
  ) async {
    await tester.pumpWidget(_app(pages: [], index: 0, onChanged: (_) {}));
    expect(find.byType(DocumentPageNavigator), findsOneWidget);
    expect(find.byType(Row), findsNothing);
    await tester.pumpWidget(_app(pages: [1], index: 2, onChanged: (_) {}));
    expect(find.byType(Row), findsNothing);
  });
}
