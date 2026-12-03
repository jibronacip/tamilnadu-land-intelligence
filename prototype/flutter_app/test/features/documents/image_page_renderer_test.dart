import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:tamilnadu_land_intelligence/features/documents/data/image_page_renderer.dart';
import 'package:tamilnadu_land_intelligence/features/documents/domain/document_artifact.dart';
import 'package:tamilnadu_land_intelligence/features/documents/domain/page_render_plan.dart';

void main() {
  late Directory temporaryDirectory;
  late File sourceFile;

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'image-page-render-test-',
    );
    final sourceImage = img.Image(width: 100, height: 50);
    sourceFile = File('${temporaryDirectory.path}/source.png');
    await sourceFile.writeAsBytes(img.encodePng(sourceImage));
  });

  tearDown(() async {
    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(recursive: true);
    }
  });

  DocumentArtifact artifact({
    DocumentMediaType mediaType = DocumentMediaType.png,
  }) =>
      DocumentArtifact(
        id: 'a' * 32,
        caseId: 'synthetic-case',
        originalFileName: 'synthetic-source.png',
        mediaType: mediaType,
        byteLength: 1024,
        sha256: 'b' * 64,
        relativeStoragePath: 'documents/${'a' * 32}/original.png',
        importedAt: DateTime.utc(2026, 12, 3),
        integrityState: DocumentIntegrityState.verified,
      );

  test('decodes and encodes a bounded PNG derivative', () async {
    final renderer = ImagePageRenderer(
      planner: const PageRenderPlanner(
        limits: PageRenderLimits(
          maxDimensionPixels: 20,
          maxPixels: 400,
          maxRawRgbaBytes: 1600,
        ),
      ),
    );
    final originalBytes = await sourceFile.readAsBytes();

    final result = await renderer.render(
      artifact: artifact(),
      originalPath: sourceFile.path,
    );

    expect(result.pageNumber, 1);
    expect(result.sourceWidth, 100);
    expect(result.sourceHeight, 50);
    expect(result.widthPixels, 20);
    expect(result.heightPixels, 10);
    expect(result.coordinateFrameVersion,
        'image-exif-oriented-top-left-v1');
    expect(result.pngBytes.take(8), [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
    expect(await sourceFile.readAsBytes(), originalBytes);
  });

  test('rejects a PDF artifact', () async {
    final renderer = ImagePageRenderer();

    await expectLater(
      renderer.render(
        artifact: artifact(mediaType: DocumentMediaType.pdf),
        originalPath: sourceFile.path,
      ),
      throwsA(
        isA<ImagePageRenderFailure>().having(
          (failure) => failure.code,
          'code',
          'not_an_image',
        ),
      ),
    );
  });

  test('rejects a missing source file', () async {
    final renderer = ImagePageRenderer();

    await expectLater(
      renderer.render(
        artifact: artifact(),
        originalPath: '${temporaryDirectory.path}/missing.png',
      ),
      throwsA(
        isA<ImagePageRenderFailure>().having(
          (failure) => failure.code,
          'code',
          'source_file_missing',
        ),
      ),
    );
  });

  test('returns a typed failure for corrupt image bytes', () async {
    final corrupt = File('${temporaryDirectory.path}/corrupt.png');
    await corrupt.writeAsBytes([1, 2, 3, 4, 5]);

    final renderer = ImagePageRenderer();
    await expectLater(
      renderer.render(
        artifact: artifact(),
        originalPath: corrupt.path,
      ),
      throwsA(isA<ImagePageRenderFailure>()),
    );
  });
}
