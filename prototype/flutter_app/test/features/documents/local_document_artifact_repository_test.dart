import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tamilnadu_land_intelligence/features/documents/data/local_document_artifact_repository.dart';
import 'package:tamilnadu_land_intelligence/features/documents/domain/document_artifact.dart';
import 'package:tamilnadu_land_intelligence/features/documents/domain/document_import_repository.dart';

class _MemorySource implements DocumentImportSource {
  _MemorySource(this.name, this.bytes);

  @override
  final String name;
  final List<int> bytes;

  @override
  Future<int> length() async => bytes.length;

  @override
  Stream<List<int>> openRead() async* {
    for (var offset = 0; offset < bytes.length; offset += 3) {
      yield bytes.skip(offset).take(3).toList();
    }
  }
}

void main() {
  late Directory root;
  late LocalDocumentArtifactRepository repository;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('land-documents-test-');
    repository = LocalDocumentArtifactRepository(rootDirectory: root);
  });

  tearDown(() async {
    if (await root.exists()) await root.delete(recursive: true);
  });

  test('imports a PDF into private storage and persists its metadata', () async {
    final bytes = '%PDF-1.7\nsynthetic document bytes'.codeUnits;
    final artifact = await repository.importFile(
      caseId: 'synthetic-case-01',
      source: _MemorySource('sample-deed.pdf', bytes),
    );

    expect(artifact.mediaType, DocumentMediaType.pdf);
    expect(artifact.integrityState, DocumentIntegrityState.verified);
    expect(artifact.byteLength, bytes.length);
    expect(artifact.sha256, hasLength(64));

    final path = await repository.getOriginalPath(artifact.id);
    expect(await File(path).readAsBytes(), orderedEquals(bytes));

    final stored = await repository.getAll();
    expect(stored, hasLength(1));
    expect(stored.single.id, artifact.id);
    expect(stored.single.originalFileName, 'sample-deed.pdf');
  });

  test('detects media type from file signature, not file extension', () async {
    final bytes = [
      0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00,
    ];
    final artifact = await repository.importFile(
      caseId: 'synthetic-case-01',
      source: _MemorySource('misleading-file.pdf', bytes),
    );

    expect(artifact.mediaType, DocumentMediaType.png);
    expect(artifact.relativeStoragePath, endsWith('.png'));
  });

  test('rejects unsupported bytes and removes the partial import', () async {
    await expectLater(
      repository.importFile(
        caseId: 'synthetic-case-01',
        source: _MemorySource('not-a-document.pdf', [1, 2, 3, 4]),
      ),
      throwsA(isA<DocumentImportFailure>()),
    );

    final documentsDirectory = Directory('${root.path}/documents');
    expect(
      await documentsDirectory.list().toList(),
      isEmpty,
    );
    expect(await repository.getAll(), isEmpty);
  });

  test('rejects files above the configured size limit', () async {
    final limited = LocalDocumentArtifactRepository(
      rootDirectory: root,
      maxFileBytes: 8,
    );

    await expectLater(
      limited.importFile(
        caseId: 'synthetic-case-01',
        source: _MemorySource('large.pdf', '%PDF-1.7-more-than-eight'.codeUnits),
      ),
      throwsA(isA<DocumentImportFailure>()),
    );
  });

  test('deletes the original and removes its index entry', () async {
    final artifact = await repository.importFile(
      caseId: 'synthetic-case-01',
      source: _MemorySource(
        'sample.pdf',
        '%PDF-1.7\nsynthetic'.codeUnits,
      ),
    );

    final path = await repository.getOriginalPath(artifact.id);
    await repository.delete(artifact.id);

    expect(await File(path).exists(), isFalse);
    expect(await repository.getAll(), isEmpty);
  });

  test('rejects empty case identifiers', () async {
    await expectLater(
      repository.importFile(
        caseId: ' ',
        source: _MemorySource('sample.pdf', '%PDF-1.7'.codeUnits),
      ),
      throwsA(isA<DocumentImportFailure>()),
    );
  });
}
