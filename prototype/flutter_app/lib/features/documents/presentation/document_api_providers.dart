import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client_provider.dart';
import '../data/api_document_repository.dart';
import '../data/file_selector_document_picker.dart';
import 'document_import_providers.dart';

final apiDocumentRepositoryProvider = Provider<DocumentRepository>((ref) {
  return ApiDocumentRepository(ref.watch(apiClientProvider));
});

final caseDocumentsProvider = FutureProvider.family<List<CaseDocument>, String>(
  (ref, caseId) {
    return ref.watch(apiDocumentRepositoryProvider).getDocuments(caseId);
  },
);

final documentUploadServiceProvider = Provider<DocumentUploadService>((ref) {
  return DocumentUploadService(
    picker: ref.watch(documentPickerProvider),
    repository: ref.watch(apiDocumentRepositoryProvider),
  );
});

class DocumentUploadService {
  const DocumentUploadService({required this.picker, required this.repository});

  final FileSelectorDocumentPicker picker;
  final DocumentRepository repository;

  Future<DocumentUploadResult?> pickAndUpload({required String caseId}) async {
    final source = await picker.pickOne();
    if (source == null) return null;
    return repository.uploadDocument(caseId: caseId, source: source);
  }
}
