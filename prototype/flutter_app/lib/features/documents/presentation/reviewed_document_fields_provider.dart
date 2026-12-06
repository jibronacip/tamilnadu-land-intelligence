import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/document_extraction.dart';
import '../domain/reviewed_document_field.dart';
import 'document_api_providers.dart';
import 'document_extraction_providers.dart';

final reviewedDocumentFieldsProvider =
    FutureProvider.family<List<ReviewedDocumentField>, String>((
      ref,
      caseId,
    ) async {
      final documents = await ref.watch(caseDocumentsProvider(caseId).future);
      final extractionRepository = ref.read(
        documentExtractionRepositoryProvider,
      );
      final fields = <ReviewedDocumentField>[];

      for (final document in documents.where((item) => item.isAvailable)) {
        final bundle = await extractionRepository.getExtractions(
          caseId: caseId,
          documentVersionId: document.documentVersionId,
        );
        final runsById = {for (final run in bundle.runs) run.id: run};

        for (final field in bundle.fields) {
          final run = runsById[field.extractionRunId];
          if (run == null || !['succeeded', 'partial'].contains(run.status)) {
            continue;
          }

          final latestReview = field.reviewEvents.isEmpty
              ? null
              : field.reviewEvents.last;
          final accepted =
              latestReview?.action == FieldReviewAction.confirmed ||
              latestReview?.action == FieldReviewAction.corrected;
          fields.add(
            ReviewedDocumentField(
              fieldExtractionId: field.id,
              reviewEventId: latestReview?.id,
              documentVersionId: document.documentVersionId,
              documentName: document.originalFilename,
              pageNumber: field.pageNumber,
              fieldKey: latestReview?.fieldKey ?? field.fieldKey,
              rawText: field.rawText,
              reviewedValue: accepted
                  ? latestReview!.action == FieldReviewAction.corrected
                        ? latestReview.submittedValue
                        : field.normalizedValue ??
                              field.parsedValue ??
                              field.rawText
                  : null,
              reviewAction: latestReview?.action,
              reviewedAt: latestReview?.createdAt,
              engineName: run.engineName,
              engineVersion: run.engineVersion,
            ),
          );
        }
      }

      fields.sort((left, right) {
        final documentOrder = left.documentName.compareTo(right.documentName);
        if (documentOrder != 0) return documentOrder;
        final pageOrder = left.pageNumber.compareTo(right.pageNumber);
        if (pageOrder != 0) return pageOrder;
        return left.fieldKey.compareTo(right.fieldKey);
      });
      return List.unmodifiable(fields);
    });
