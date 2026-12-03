import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

import '../domain/document_artifact.dart';
import '../domain/rendered_page_derivative.dart';
import '../domain/rendered_page_repository.dart';

class LocalRenderedPageRepository implements RenderedPageRepository {
  LocalRenderedPageRepository({Directory? rootDirectory})
      : _providedRoot = rootDirectory;

  final Directory? _providedRoot;

  Future<Directory> get _root async =>
      _providedRoot ?? await getApplicationSupportDirectory();

  @override
  Future<RenderedPageDerivative> save({
    required String artifactId,
    required int pageNumber,
    required int widthPixels,
    required int heightPixels,
    required double sourceWidth,
    required double sourceHeight,
    required String sourceUnit,
    required int sourceRotationDegrees,
    required String coordinateFrameVersion,
    required List<int> pngBytes,
  }) async {
    if (!_validId(artifactId)) {
      throw const RenderedPageStorageFailure('invalid_artifact_id');
    }
    if (pageNumber < 1 ||
        widthPixels < 1 ||
        heightPixels < 1 ||
        !sourceWidth.isFinite ||
        !sourceHeight.isFinite ||
        sourceWidth <= 0 ||
        sourceHeight <= 0 ||
        ![0, 90, 180, 270].contains(sourceRotationDegrees)) {
      throw const RenderedPageStorageFailure('invalid_page_metadata');
    }
    final isPdfFrame =
        coordinateFrameVersion == 'pdf-unrotated-top-left-v1' &&
        sourceUnit == DocumentPageUnit.pdfPoint.name;
    final isImageFrame =
        coordinateFrameVersion == 'image-exif-oriented-top-left-v1' &&
        sourceUnit == DocumentPageUnit.imagePixel.name &&
        sourceRotationDegrees == 0;
    if (!isPdfFrame && !isImageFrame) {
      throw const RenderedPageStorageFailure('unsupported_coordinate_frame');
    }
    if (pngBytes.length < 8 ||
        pngBytes.length > 64 * 1024 * 1024 ||
        !_hasPngSignature(pngBytes)) {
      throw const RenderedPageStorageFailure('invalid_png_derivative');
    }

    final root = await _root;
    final id = _newId();
    final directory = Directory('${root.path}/derivatives/$artifactId');
    await directory.create(recursive: true);
    final relativePath = 'derivatives/$artifactId/$id.png';
    final imageFile = File('${root.path}/$relativePath');
    final imageTemporary = File('${imageFile.path}.part');
    final metadataFile = File('${root.path}/derivatives/$artifactId/$id.json');
    final metadataTemporary = File('${metadataFile.path}.part');

    try {
      await imageTemporary.writeAsBytes(pngBytes, flush: true);
      final digest = sha256.convert(pngBytes).toString();
      final derivative = RenderedPageDerivative(
        id: id,
        artifactId: artifactId,
        pageNumber: pageNumber,
        widthPixels: widthPixels,
        heightPixels: heightPixels,
        sourceWidth: sourceWidth,
        sourceHeight: sourceHeight,
        sourceUnit: sourceUnit,
        sourceRotationDegrees: sourceRotationDegrees,
        coordinateFrameVersion: coordinateFrameVersion,
        sha256: digest,
        byteLength: pngBytes.length,
        relativeStoragePath: relativePath,
        createdAt: DateTime.now().toUtc(),
      );
      await metadataTemporary.writeAsString(derivative.encode(), flush: true);
      await imageTemporary.rename(imageFile.path);
      await metadataTemporary.rename(metadataFile.path);
      return derivative;
    } catch (_) {
      if (await imageTemporary.exists()) await imageTemporary.delete();
      if (await metadataTemporary.exists()) await metadataTemporary.delete();
      if (await imageFile.exists() && !await metadataFile.exists()) {
        await imageFile.delete();
      }
      rethrow;
    }
  }

  @override
  Future<List<RenderedPageDerivative>> getForArtifact(String artifactId) async {
    if (!_validId(artifactId)) {
      throw const RenderedPageStorageFailure('invalid_artifact_id');
    }
    final root = await _root;
    final directory = Directory('${root.path}/derivatives/$artifactId');
    if (!await directory.exists()) return const [];

    final derivatives = <RenderedPageDerivative>[];
    await for (final entity in directory.list(followLinks: false)) {
      if (entity is! File || !entity.path.endsWith('.json')) continue;
      try {
        final decoded = jsonDecode(await entity.readAsString());
        if (decoded is! Map<String, dynamic>) continue;
        final derivative = RenderedPageDerivative.fromJson(decoded);
        if (derivative.artifactId != artifactId ||
            !_validId(derivative.id) ||
            derivative.relativeStoragePath !=
                'derivatives/$artifactId/${derivative.id}.png') {
          continue;
        }
        final image = File('${root.path}/${derivative.relativeStoragePath}');
        if (!await image.exists() ||
            await image.length() != derivative.byteLength) {
          continue;
        }
        derivatives.add(derivative);
      } on FormatException {
        continue;
      } on TypeError {
        continue;
      }
    }
    derivatives.sort((a, b) {
      final pageOrder = a.pageNumber.compareTo(b.pageNumber);
      return pageOrder != 0 ? pageOrder : a.createdAt.compareTo(b.createdAt);
    });
    return derivatives;
  }

  @override
  Future<String> getPath(String derivativeId) async {
    if (!_validId(derivativeId)) {
      throw const RenderedPageStorageFailure('derivative_not_found');
    }
    final root = await _root;
    final base = Directory('${root.path}/derivatives');
    if (!await base.exists()) {
      throw const RenderedPageStorageFailure('derivative_not_found');
    }
    await for (final entity in base.list(recursive: true, followLinks: false)) {
      if (entity is! File || !entity.path.endsWith('/$derivativeId.json')) {
        continue;
      }
      try {
        final decoded = jsonDecode(await entity.readAsString());
        if (decoded is! Map<String, dynamic>) continue;
        final derivative = RenderedPageDerivative.fromJson(decoded);
        if (derivative.id != derivativeId ||
            !_validId(derivative.artifactId) ||
            derivative.relativeStoragePath !=
                'derivatives/${derivative.artifactId}/$derivativeId.png') {
          continue;
        }
        final file = File('${root.path}/${derivative.relativeStoragePath}');
        if (await file.exists() &&
            await file.length() == derivative.byteLength) {
          final digest = sha256.convert(await file.readAsBytes()).toString();
          if (digest == derivative.sha256) return file.path;
        }
      } on FormatException {
        continue;
      } on TypeError {
        continue;
      }
    }
    throw const RenderedPageStorageFailure('derivative_not_found');
  }

  @override
  Future<void> deleteForArtifact(String artifactId) async {
    if (!_validId(artifactId)) return;
    final root = await _root;
    final directory = Directory('${root.path}/derivatives/$artifactId');
    if (await directory.exists()) {
      await directory.delete(recursive: true);
    }
  }

  static bool _validId(String value) =>
      RegExp(r'^[a-f0-9]{32}$').hasMatch(value);

  static bool _hasPngSignature(List<int> bytes) {
    const signature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
    for (var i = 0; i < signature.length; i++) {
      if (bytes[i] != signature[i]) return false;
    }
    return true;
  }

  static String _newId() {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }
}
