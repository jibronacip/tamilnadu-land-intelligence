import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tamilnadu_land_intelligence/features/cases/domain/land_case.dart';
import 'package:tamilnadu_land_intelligence/features/cases/presentation/case_api_providers.dart';
import 'package:tamilnadu_land_intelligence/features/documents/data/api_document_extraction_repository.dart';
import 'package:tamilnadu_land_intelligence/features/documents/domain/document_extraction.dart';
import 'package:tamilnadu_land_intelligence/features/documents/presentation/document_extraction_providers.dart';
import 'package:tamilnadu_land_intelligence/features/documents/presentation/document_extraction_review_page.dart';
import 'package:tamilnadu_land_intelligence/l10n/app_localizations.dart';

class _ReviewRepository implements DocumentExtractionRepository {
  _ReviewRepository(this.bundle);
  final DocumentExtractionBundle bundle;
  final submissions =
      <
        ({
          String caseId,
          String documentVersionId,
          String fieldId,
          FieldReviewAction action,
          Object? submittedValue,
          String? reason,
          String fieldKey,
        })
      >[];

  @override
  Future<DocumentExtractionBundle> getExtractions({
    required String caseId,
    required String documentVersionId,
  }) async => bundle;

  @override
  Future<FieldReviewEvent> submitReview({
    required String caseId,
    required String documentVersionId,
    required String extractionRunId,
    required String fieldId,
    required FieldReviewAction action,
    Object? submittedValue,
    String? reason,
    String fieldKey = 'ocr_text',
  }) async {
    submissions.add((
      caseId: caseId,
      documentVersionId: documentVersionId,
      fieldId: fieldId,
      action: action,
      submittedValue: submittedValue,
      reason: reason,
      fieldKey: fieldKey,
    ));
    return FieldReviewEvent(
      id: 'review-1',
      action: action,
      reviewerUserId: 'reviewer-1',
      createdAt: DateTime.utc(2026, 12, 6),
      submittedValue: submittedValue,
      reason: reason,
      fieldKey: fieldKey,
    );
  }
}

DocumentExtractionBundle _bundle({bool empty = false, bool twoPages = false}) {
  if (empty) {
    return const DocumentExtractionBundle(runs: [], pages: [], fields: []);
  }
  final pages = [
    const DocumentPageInfo(
      id: 'page-1',
      pageNumber: 1,
      sourceWidth: 595,
      sourceHeight: 842,
      dimensionUnit: 'pdf_point',
      intrinsicRotation: 0,
      processingStatus: 'rendered',
    ),
    if (twoPages)
      const DocumentPageInfo(
        id: 'page-2',
        pageNumber: 2,
        sourceWidth: 595,
        sourceHeight: 842,
        dimensionUnit: 'pdf_point',
        intrinsicRotation: 0,
        processingStatus: 'rendered',
      ),
  ];
  return DocumentExtractionBundle(
    runs: [
      ExtractionRun(
        id: 'run-1',
        engineName: 'PaddleOCR',
        engineVersion: '3.7.0',
        languages: const ['ta', 'en'],
        status: 'succeeded',
        createdAt: DateTime.utc(2026, 12, 6),
      ),
    ],
    pages: pages,
    fields: [
      ExtractedDocumentField(
        id: 'field-1',
        extractionRunId: 'run-1',
        documentPageId: 'page-1',
        pageNumber: 1,
        sourceWidth: 595,
        sourceHeight: 842,
        dimensionUnit: 'pdf_point',
        fieldKey: 'patta_number',
        rawText: 'Patta No. 123',
        confidence: 0.98,
        engineName: 'PaddleOCR',
        engineVersion: '3.7.0',
        coordinateFrameVersion: 'normalized-top-left-unrotated-v1',
        reviewEvents: const [],
      ),
      if (twoPages)
        ExtractedDocumentField(
          id: 'field-2',
          extractionRunId: 'run-1',
          documentPageId: 'page-2',
          pageNumber: 2,
          sourceWidth: 595,
          sourceHeight: 842,
          dimensionUnit: 'pdf_point',
          fieldKey: 'survey_number',
          rawText: 'Survey No. 45/2',
          confidence: 0.96,
          engineName: 'PaddleOCR',
          engineVersion: '3.7.0',
          coordinateFrameVersion: 'normalized-top-left-unrotated-v1',
          reviewEvents: const [],
        ),
    ],
  );
}

Widget _app({
  required String role,
  required DocumentExtractionBundle bundle,
  required _ReviewRepository repository,
}) {
  const caseId = 'case-1';
  const versionId = 'version-1';
  return ProviderScope(
    overrides: [
      caseDetailProvider(caseId).overrideWith(
        (ref) async => LandCase(
          id: caseId,
          title: 'Gingee land',
          status: 'active',
          role: role,
          createdAt: DateTime.utc(2026, 1, 1),
          updatedAt: DateTime.utc(2026, 1, 2),
        ),
      ),
      documentExtractionsProvider((
        caseId: caseId,
        documentVersionId: versionId,
      )).overrideWith((ref) async => bundle),
      documentExtractionRepositoryProvider.overrideWith((ref) => repository),
    ],
    child: MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: const DocumentExtractionReviewPage(
        caseId: caseId,
        documentVersionId: versionId,
      ),
    ),
  );
}

void main() {
  testWidgets(
    'shows source OCR provenance and navigates between document pages',
    (tester) async {
      final bundle = _bundle(twoPages: true);
      final repository = _ReviewRepository(bundle);
      await tester.pumpWidget(
        _app(role: 'owner', bundle: bundle, repository: repository),
      );
      await tester.pumpAndSettle();

      expect(find.text('Extracted fields'), findsOneWidget);
      expect(find.text('Patta No. 123'), findsOneWidget);
      expect(find.text('PaddleOCR 3.7.0'), findsOneWidget);
      await tester.tap(find.byTooltip('Next page'));
      await tester.pumpAndSettle();
      expect(find.text('Survey No. 45/2'), findsOneWidget);
    },
  );

  testWidgets('viewer sees OCR evidence but has no review actions', (
    tester,
  ) async {
    final bundle = _bundle();
    await tester.pumpWidget(
      _app(
        role: 'viewer',
        bundle: bundle,
        repository: _ReviewRepository(bundle),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Patta No. 123'), findsOneWidget);
    expect(find.text('Confirm'), findsNothing);
    expect(find.text('Correct'), findsNothing);
  });

  testWidgets(
    'shows a clear state when extraction has not produced pages or runs',
    (tester) async {
      final bundle = _bundle(empty: true);
      await tester.pumpWidget(
        _app(
          role: 'owner',
          bundle: bundle,
          repository: _ReviewRepository(bundle),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('No OCR extraction run has been recorded yet'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'reviewer can confirm a field and save its semantic classification',
    (tester) async {
      final bundle = _bundle();
      final repository = _ReviewRepository(bundle);
      await tester.pumpWidget(
        _app(role: 'reviewer', bundle: bundle, repository: repository),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Confirm').first);
      await tester.pumpAndSettle();
      expect(find.text('Field type'), findsOneWidget);
      await tester.tap(find.text('Save review'));
      await tester.pumpAndSettle();

      expect(repository.submissions, hasLength(1));
      expect(repository.submissions.single.action, FieldReviewAction.confirmed);
      expect(repository.submissions.single.fieldKey, 'ocr_text');
      expect(find.textContaining('Review saved'), findsOneWidget);
    },
  );
}
