import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import '../domain/document_artifact.dart';
import '../domain/page_render_plan.dart';

const imageOrientedCoordinateFrameVersion =
    'image-exif-oriented-top-left-v1';

class ImagePageRenderResult {
  const ImagePageRenderResult({
    required this.artifactId,
    required this.pageNumber,
    required this.sourceWidth,
    required this.sourceHeight,
    required this.widthPixels,
    required this.heightPixels,
    required this.coordinateFrameVersion,
    required this.pngBytes,
  });

  final String artifactId;
  final int pageNumber;
  final double sourceWidth;
  final double sourceHeight;
  final int widthPixels;
  final int heightPixels;
  final String coordinateFrameVersion;
  final Uint8List pngBytes;
}

class ImagePageRenderer {
  ImagePageRenderer({this.planner = const PageRenderPlanner()});

  final PageRenderPlanner planner;

  Future<ImagePageRenderResult> render({
    required DocumentArtifact artifact,
    required String originalPath,
  }) async {
    if (artifact.mediaType == DocumentMediaType.pdf) {
      throw const ImagePageRenderFailure('not_an_image');
    }

    final source = File(originalPath);
    if (!await source.exists()) {
      throw const ImagePageRenderFailure('source_file_missing');
    }

    ui.ImmutableBuffer? buffer;
    ui.ImageDescriptor? descriptor;
    ui.Codec? codec;
    ui.Image? image;
    try {
      buffer = await ui.ImmutableBuffer.fromFilePath(originalPath);
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      buffer = null; // ImageDescriptor owns the encoded buffer now.

      final plan = planner.plan(
        artifact,
        DocumentPage(
          artifactId: artifact.id,
          pageNumber: 1,
          width: descriptor.width.toDouble(),
          height: descriptor.height.toDouble(),
          unit: DocumentPageUnit.imagePixel,
          intrinsicRotationDegrees: 0,
        ),
      );

      codec = await descriptor.instantiateCodec(
        targetWidth: plan.outputWidth,
        targetHeight: plan.outputHeight,
        targetFormat: ui.TargetPixelFormat.bgra8888,
      );
      final frame = await codec.getNextFrame();
      image = frame.image;

      if (image.width != plan.outputWidth ||
          image.height != plan.outputHeight) {
        throw const ImagePageRenderFailure('render_dimension_mismatch');
      }

      final encoded = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      if (encoded == null || encoded.lengthInBytes == 0) {
        throw const ImagePageRenderFailure('empty_render_output');
      }
      if (encoded.lengthInBytes > 64 * 1024 * 1024) {
        throw const ImagePageRenderFailure('encoded_derivative_too_large');
      }

      return ImagePageRenderResult(
        artifactId: artifact.id,
        pageNumber: 1,
        sourceWidth: descriptor.width.toDouble(),
        sourceHeight: descriptor.height.toDouble(),
        widthPixels: image.width,
        heightPixels: image.height,
        coordinateFrameVersion: imageOrientedCoordinateFrameVersion,
        pngBytes: encoded.buffer.asUint8List(
          encoded.offsetInBytes,
          encoded.lengthInBytes,
        ),
      );
    } on ImagePageRenderFailure {
      rethrow;
    } catch (_) {
      throw const ImagePageRenderFailure('image_render_failed');
    } finally {
      image?.dispose();
      codec?.dispose();
      descriptor?.dispose();
      buffer?.dispose();
    }
  }
}

class ImagePageRenderFailure implements Exception {
  const ImagePageRenderFailure(this.code);

  final String code;

  @override
  String toString() => 'ImagePageRenderFailure($code)';
}
