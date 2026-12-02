import 'document_artifact.dart';

abstract interface class DocumentImportSource {
  String get name;
  Future<int> length();
  Stream<List<int>> openRead();
}

abstract interface class DocumentArtifactRepository {
  Future<List<DocumentArtifact>> getAll();

  Future<DocumentArtifact> importFile({
    required String caseId,
    required DocumentImportSource source,
  });

  Future<String> getOriginalPath(String artifactId);

  Future<void> delete(String artifactId);
}

class DocumentImportFailure implements Exception {
  const DocumentImportFailure(this.code);

  final String code;

  @override
  String toString() => 'DocumentImportFailure($code)';
}
