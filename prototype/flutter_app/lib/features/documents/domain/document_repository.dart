import '../../../../data/demo_data.dart';

abstract interface class DocumentRepository {
  Future<List<DemoDocument>> getDocuments();
}
