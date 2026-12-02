import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tamilnadu_land_intelligence/data/demo_data.dart';
import 'package:tamilnadu_land_intelligence/features/documents/domain/document_repository.dart';
import 'package:tamilnadu_land_intelligence/features/documents/presentation/document_providers.dart';

class _FakeDocumentRepository implements DocumentRepository {
  _FakeDocumentRepository(this.documents);

  final List<DemoDocument> documents;

  @override
  Future<List<DemoDocument>> getDocuments() async => documents;
}

class _FailingDocumentRepository implements DocumentRepository {
  @override
  Future<List<DemoDocument>> getDocuments() async {
    throw StateError('Synthetic repository failure');
  }
}

void main() {
  test('documents provider reads from the repository abstraction', () async {
    const document = DemoDocument(
      title: 'Synthetic deed',
      subtitle: 'Test fixture',
      kind: 'DEED',
      iconCode: 0,
      status: EvidenceStatus.reviewed,
      statusLabel: 'Reviewed',
      pages: 2,
    );
    final container = ProviderContainer(
      overrides: [
        documentRepositoryProvider.overrideWithValue(
          _FakeDocumentRepository(const [document]),
        ),
      ],
    );
    addTearDown(container.dispose);

    final documents = await container.read(documentsProvider.future);

    expect(documents, hasLength(1));
    expect(documents.single.title, 'Synthetic deed');
  });

  test('documents provider exposes repository failures', () async {
    final container = ProviderContainer(
      overrides: [
        documentRepositoryProvider.overrideWithValue(
          _FailingDocumentRepository(),
        ),
      ],
    );
    addTearDown(container.dispose);

    await expectLater(
      container.read(documentsProvider.future),
      throwsA(isA<StateError>()),
    );
  });
}
