import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/demo_data.dart';
import '../data/demo_document_repository.dart';
import '../domain/document_repository.dart';

final documentRepositoryProvider = Provider<DocumentRepository>(
  (ref) => DemoDocumentRepository(),
);

final documentsProvider = FutureProvider<List<DemoDocument>>((ref) {
  return ref.watch(documentRepositoryProvider).getDocuments();
});
