import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:tamilnadu_land_intelligence/features/documents/data/image_page_renderer.dart';
import 'package:tamilnadu_land_intelligence/features/documents/domain/document_artifact.dart';
import 'package:tamilnadu_land_intelligence/features/documents/domain/page_render_plan.dart';

List<int> _jpegWithExifOrientation(List<int> jpeg, int orientation) {
  if (jpeg.length < 2 || jpeg[0] != 0xFF || jpeg[1] != 0xD8) {
    throw ArgumentError('Expected JPEG bytes');
  }
  final tiff = <int>[
    0x49, 0x49, 0x2A, 0x00, // Little-endian TIFF header.
    0x08, 0x00, 0x00, 0x00, // First IFD offset.
    0x01, 0x00, // One IFD entry.
    0x12, 0x01, // Orientation tag 0x0112.
    0x03, 0x00, // SHORT.
    0x01, 0x00, 0x00, 0x00, // One value.
    orientation, 0x00, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x00, // Next IFD offset.
  ];
  final payload = <int>[0x45, 0x78, 0x69, 0x66, 0x00, 0x00, ...tiff];
  final segmentLength = payload.length + 2;
  final app1 = <int>[
    0xFF, 0xE1,
    (segmentLength >> 8) & 0xFF,
    segmentLength & 0xFF,
    ...payload,
  ];
  return [...jpeg.take(2), ...app1, ...jpeg.skip(2)];
}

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
    required List<int> bytes,
    DocumentMediaType mediaType = DocumentMediaType.png,
  }) =>
      DocumentArtifact(
        id: 'a' * 32,
        caseId: 'synthetic-case',
        originalFileName: 'synthetic-source.png',
        mediaType: mediaType,
        byteLength: bytes.length,
        sha256: sha256.convert(bytes).toString(),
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
      artifact: artifact(bytes: originalBytes),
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

  test('applies all eight EXIF orientation values to decoded dimensions', () async {
    final source = img.Image(width: 80, height: 40);
    final encodedJpeg = img.encodeJpg(source, quality: 100);
    final renderer = ImagePageRenderer();

    for (var orientation = 1; orientation <= 8; orientation++) {
      final bytes = _jpegWithExifOrientation(encodedJpeg, orientation);
      final file = File('${temporaryDirectory.path}/orientation-$orientation.jpg');
      await file.writeAsBytes(bytes);

      final result = await renderer.render(
        artifact: artifact(
          bytes: bytes,
          mediaType: DocumentMediaType.jpeg,
        ),
        originalPath: file.path,
      );

      final quarterTurn = orientation >= 5;
      expect(result.sourceWidth, quarterTurn ? 40 : 80,
          reason: 'EXIF orientation $orientation');
      expect(result.sourceHeight, quarterTurn ? 80 : 40,
          reason: 'EXIF orientation $orientation');
      expect(result.widthPixels, quarterTurn ? 40 : 80,
          reason: 'EXIF orientation $orientation');
      expect(result.heightPixels, quarterTurn ? 80 : 40,
          reason: 'EXIF orientation $orientation');
      expect(result.coordinateFrameVersion,
          'image-exif-oriented-top-left-v1');
    }
  });

  test('rejects an original image whose digest differs from its metadata', () async {
    final originalBytes = await sourceFile.readAsBytes();
    final alteredMetadataBytes = [...originalBytes];
    alteredMetadataBytes[alteredMetadataBytes.length - 1] ^= 0x01;

    await expectLater(
      ImagePageRenderer().render(
        artifact: artifact(bytes: alteredMetadataBytes),
        originalPath: sourceFile.path,
      ),
      throwsA(
        isA<ImagePageRenderFailure>().having(
          (failure) => failure.code,
          'code',
          'source_integrity_mismatch',
        ),
      ),
    );
  });

  test('rejects a PDF artifact', () async {
    final renderer = ImagePageRenderer();

    await expectLater(
      renderer.render(
        artifact: artifact(
          bytes: await sourceFile.readAsBytes(),
          mediaType: DocumentMediaType.pdf,
        ),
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
        artifact: artifact(bytes: await sourceFile.readAsBytes()),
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
        artifact: artifact(bytes: await corrupt.readAsBytes()),
        originalPath: corrupt.path,
      ),
      throwsA(isA<ImagePageRenderFailure>()),
    );
  });
}
