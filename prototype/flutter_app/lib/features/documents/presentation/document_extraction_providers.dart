import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client_provider.dart';
import '../data/api_document_extraction_repository.dart';
import '../domain/document_extraction.dart';

final documentExtractionRepositoryProvider =
    Provider<DocumentExtractionRepository>((ref) {
      return ApiDocumentExtractionRepository(ref.watch(apiClientProvider));
    });

final documentExtractionsProvider =
    FutureProvider.family<
      DocumentExtractionBundle,
      ({String caseId, String documentVersionId})
    >(
      (ref, request) => ref
          .watch(documentExtractionRepositoryProvider)
          .getExtractions(
            caseId: request.caseId,
            documentVersionId: request.documentVersionId,
          ),
    );
