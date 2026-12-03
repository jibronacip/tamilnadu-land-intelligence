import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tamilnadu_land_intelligence/features/documents/data/pdfrx_page_renderer.dart';
import 'package:tamilnadu_land_intelligence/features/documents/domain/document_artifact.dart';

void main() {
  late Directory temporaryDirectory;
  late File sourceFile;
  late List<int> sourceBytes;

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'pdf-render-integrity-test-',
    );
    sourceBytes = [0x25, 0x50, 0x44, 0x46, 0x2D, 0x31, 0x2E, 0x37];
    sourceFile = File('${temporaryDirectory.path}/source.pdf');
    await sourceFile.writeAsBytes(sourceBytes);
  });

  tearDown(() async {
    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(recursive: true);
    }
  });

  DocumentArtifact artifact({
    required int byteLength,
    required String digest,
  }) =>
      DocumentArtifact(
        id: 'a' * 32,
        caseId: 'synthetic-case',
        originalFileName: 'synthetic-source.pdf',
        mediaType: DocumentMediaType.pdf,
        byteLength: byteLength,
        sha256: digest,
        relativeStoragePath: 'documents/${'a' * 32}/original.pdf',
        importedAt: DateTime.utc(2026, 12, 3),
        integrityState: DocumentIntegrityState.verified,
      );

  test('rejects a PDF whose recorded byte length differs', () async {
    final renderer = PdfPageRenderer();

    await expectLater(
      renderer.render(
        artifact: artifact(
          byteLength: sourceBytes.length + 1,
          digest: sha256.convert(sourceBytes).toString(),
        ),
        originalPath: sourceFile.path,
        pageNumber: 1,
      ),
      throwsA(
        isA<PdfPageRenderFailure>().having(
          (failure) => failure.code,
          'code',
          'source_integrity_mismatch',
        ),
      ),
    );
  });

  test('rejects a PDF whose recorded digest differs', () async {
    final renderer = PdfPageRenderer();

    await expectLater(
      renderer.render(
        artifact: artifact(
          byteLength: sourceBytes.length,
          digest: '0' * 64,
        ),
        originalPath: sourceFile.path,
        pageNumber: 1,
      ),
      throwsA(
        isA<PdfPageRenderFailure>().having(
          (failure) => failure.code,
          'code',
          'source_integrity_mismatch',
        ),
      ),
    );
  });

  test('rejects an unreadable source with a typed integrity failure', () async {
    final renderer = PdfPageRenderer();
    final directoryPath = temporaryDirectory.path;

    await expectLater(
      renderer.render(
        artifact: artifact(
          byteLength: 10,
          digest: '0' * 64,
        ),
        originalPath: directoryPath,
        pageNumber: 1,
      ),
      throwsA(isA<PdfPageRenderFailure>()),
    );
  });
}
