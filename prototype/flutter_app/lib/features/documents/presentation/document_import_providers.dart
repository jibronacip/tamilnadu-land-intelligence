import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/file_selector_document_picker.dart';
import '../data/local_document_artifact_repository.dart';
import '../domain/document_artifact.dart';
import '../domain/document_import_repository.dart';

final documentArtifactRepositoryProvider = Provider<DocumentArtifactRepository>(
  (ref) => LocalDocumentArtifactRepository(),
);

final documentPickerProvider = Provider<FileSelectorDocumentPicker>(
  (ref) => FileSelectorDocumentPicker(),
);

final importedDocumentsProvider = FutureProvider<List<DocumentArtifact>>(
  (ref) => ref.watch(documentArtifactRepositoryProvider).getAll(),
);

final documentOriginalPathProvider = FutureProvider.family<String, String>(
  (ref, artifactId) =>
      ref.watch(documentArtifactRepositoryProvider).getOriginalPath(artifactId),
);

final documentArtifactProvider =
    FutureProvider.family<DocumentArtifact?, String>((ref, artifactId) async {
      final artifacts = await ref
          .watch(documentArtifactRepositoryProvider)
          .getAll();
      for (final artifact in artifacts) {
        if (artifact.id == artifactId) return artifact;
      }
      return null;
    });

final documentImportServiceProvider = Provider<DocumentImportService>(
  (ref) => DocumentImportService(
    picker: ref.watch(documentPickerProvider),
    repository: ref.watch(documentArtifactRepositoryProvider),
  ),
);

class DocumentImportService {
  const DocumentImportService({required this.picker, required this.repository});

  final FileSelectorDocumentPicker picker;
  final DocumentArtifactRepository repository;

  Future<DocumentArtifact?> pickAndImport({required String caseId}) async {
    final source = await picker.pickOne();
    if (source == null) return null;
    return repository.importFile(caseId: caseId, source: source);
  }
}
