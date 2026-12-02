import '../../../../data/demo_data.dart';
import '../domain/document_repository.dart';

class DemoDocumentRepository implements DocumentRepository {
  @override
  Future<List<DemoDocument>> getDocuments() async {
    return DemoData.documents;
  }
}
