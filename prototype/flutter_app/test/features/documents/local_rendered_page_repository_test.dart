import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tamilnadu_land_intelligence/features/documents/data/local_rendered_page_repository.dart';
import 'package:tamilnadu_land_intelligence/features/documents/domain/rendered_page_repository.dart';

const _png = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 1, 2, 3];

void main() {
  late Directory temporaryDirectory;
  late LocalRenderedPageRepository repository;

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'rendered-page-test-',
    );
    repository = LocalRenderedPageRepository(
      rootDirectory: temporaryDirectory,
    );
  });

  tearDown(() async {
    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(recursive: true);
    }
  });

  Future<dynamic> save() => repository.save(
        artifactId: 'a' * 32,
        pageNumber: 2,
        widthPixels: 1200,
        heightPixels: 1600,
        sourceWidth: 612,
        sourceHeight: 792,
        sourceUnit: 'pdfPoint',
        sourceRotationDegrees: 90,
        coordinateFrameVersion: 'pdf-unrotated-top-left-v1',
        pngBytes: _png,
      );

  test('persists page bytes and provenance separately from original', () async {
    final derivative = await save();

    expect(derivative.artifactId, 'a' * 32);
    expect(derivative.pageNumber, 2);
    expect(derivative.widthPixels, 1200);
    expect(derivative.sourceRotationDegrees, 90);
    expect(derivative.coordinateFrameVersion, 'pdf-unrotated-top-left-v1');
    expect(derivative.byteLength, _png.length);
    expect(derivative.sha256, isNotEmpty);

    final path = await repository.getPath(derivative.id);
    expect(await File(path).readAsBytes(), _png);

    final listed = await repository.getForArtifact('a' * 32);
    expect(listed, hasLength(1));
    expect(listed.single.id, derivative.id);
  });

  test('refuses a derivative whose stored bytes no longer match its digest', () async {
    final derivative = await save();
    final path = await repository.getPath(derivative.id);
    await File(path).writeAsBytes([..._png, 9]);

    await expectLater(
      repository.getPath(derivative.id),
      throwsA(
        isA<RenderedPageStorageFailure>().having(
          (failure) => failure.code,
          'code',
          'derivative_not_found',
        ),
      ),
    );
  });

  test('persists EXIF-oriented image coordinate metadata', () async {
    final derivative = await repository.save(
      artifactId: 'a' * 32,
      pageNumber: 1,
      widthPixels: 800,
      heightPixels: 600,
      sourceWidth: 1600,
      sourceHeight: 1200,
      sourceUnit: 'imagePixel',
      sourceRotationDegrees: 0,
      coordinateFrameVersion: 'image-exif-oriented-top-left-v1',
      pngBytes: _png,
    );

    expect(derivative.sourceUnit, 'imagePixel');
    expect(derivative.coordinateFrameVersion,
        'image-exif-oriented-top-left-v1');
    expect(derivative.sourceRotationDegrees, 0);
  });

  test('does not expose derivatives for a different artifact', () async {
    await save();

    expect(await repository.getForArtifact('c' * 32), isEmpty);
  });

  test('rejects invalid artifact identifiers', () async {
    await expectLater(
      repository.getForArtifact('../outside'),
      throwsA(
        isA<RenderedPageStorageFailure>().having(
          (failure) => failure.code,
          'code',
          'invalid_artifact_id',
        ),
      ),
    );
  });

  test('rejects a coordinate frame not understood by the renderer', () async {
    await expectLater(
      repository.save(
        artifactId: 'a' * 32,
        pageNumber: 1,
        widthPixels: 100,
        heightPixels: 100,
        sourceWidth: 100,
        sourceHeight: 100,
        sourceUnit: 'imagePixel',
        sourceRotationDegrees: 0,
        coordinateFrameVersion: 'unknown-v9',
        pngBytes: _png,
      ),
      throwsA(isA<RenderedPageStorageFailure>()),
    );
  });

  test('rejects invalid PNG signature and excessive derivative size', () async {
    await expectLater(
      repository.save(
        artifactId: 'a' * 32,
        pageNumber: 1,
        widthPixels: 100,
        heightPixels: 100,
        sourceWidth: 100,
        sourceHeight: 100,
        sourceUnit: 'pdfPoint',
        sourceRotationDegrees: 0,
        coordinateFrameVersion: 'pdf-unrotated-top-left-v1',
        pngBytes: [1, 2, 3, 4, 5, 6, 7, 8],
      ),
      throwsA(isA<RenderedPageStorageFailure>()),
    );
  });

  test('deletes all page derivatives for one artifact', () async {
    final derivative = await save();
    await repository.deleteForArtifact('a' * 32);

    expect(await repository.getForArtifact('a' * 32), isEmpty);
    await expectLater(
      repository.getPath(derivative.id),
      throwsA(isA<RenderedPageStorageFailure>()),
    );
  });
}
