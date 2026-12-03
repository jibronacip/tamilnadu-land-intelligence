import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:image/image.dart' as img;
import 'package:pdfrx/pdfrx.dart';

import '../domain/document_artifact.dart';
import '../domain/page_render_plan.dart';

const pdfUnrotatedCoordinateFrameVersion =
    'pdf-unrotated-top-left-v1';

class PdfPageRenderResult {
  const PdfPageRenderResult({
    required this.artifactId,
    required this.pageNumber,
    required this.sourceWidth,
    required this.sourceHeight,
    required this.sourceRotationDegrees,
    required this.widthPixels,
    required this.heightPixels,
    required this.coordinateFrameVersion,
    required this.pngBytes,
  });

  final String artifactId;
  final int pageNumber;
  final double sourceWidth;
  final double sourceHeight;
  final int sourceRotationDegrees;
  final int widthPixels;
  final int heightPixels;
  final String coordinateFrameVersion;
  final List<int> pngBytes;
}

class PdfPageRenderer {
  PdfPageRenderer({this.planner = const PageRenderPlanner()});

  final PageRenderPlanner planner;

  Future<PdfPageRenderResult> render({
    required DocumentArtifact artifact,
    required String originalPath,
    required int pageNumber,
  }) async {
    if (artifact.mediaType != DocumentMediaType.pdf) {
      throw const PdfPageRenderFailure('not_a_pdf');
    }
    if (pageNumber < 1) {
      throw const PdfPageRenderFailure('invalid_page_number');
    }

    final source = File(originalPath);
    if (!await source.exists()) {
      throw const PdfPageRenderFailure('source_file_missing');
    }
    final sourceLength = await source.length();
    if (sourceLength <= 0 || sourceLength > 50 * 1024 * 1024) {
      throw const PdfPageRenderFailure('source_size_out_of_range');
    }
    if (sourceLength != artifact.byteLength) {
      throw const PdfPageRenderFailure('source_integrity_mismatch');
    }
    try {
      final sourceDigest = await sha256.bind(source.openRead()).first;
      if (sourceDigest.toString() != artifact.sha256) {
        throw const PdfPageRenderFailure('source_integrity_mismatch');
      }
    } on PdfPageRenderFailure {
      rethrow;
    } catch (_) {
      throw const PdfPageRenderFailure('source_integrity_check_failed');
    }

    PdfDocument? document;
    try {
      document = await PdfDocument.openFile(originalPath);
      if (pageNumber > document.pages.length) {
        throw const PdfPageRenderFailure('page_out_of_range');
      }
      final page = document.pages[pageNumber - 1];
      final rotation = page.rotation.index * 90;
      final quarterTurn = rotation == 90 || rotation == 270;
      final sourceWidth = quarterTurn ? page.height : page.width;
      final sourceHeight = quarterTurn ? page.width : page.height;

      final sourcePage = DocumentPage(
        artifactId: artifact.id,
        pageNumber: pageNumber,
        width: sourceWidth,
        height: sourceHeight,
        unit: DocumentPageUnit.pdfPoint,
        intrinsicRotationDegrees: rotation,
      );
      final plan = planner.plan(artifact, sourcePage);

      final rendered = await page.render(
        rotationOverride: PdfPageRotation.none,
        fullWidth: plan.outputWidth.toDouble(),
        fullHeight: plan.outputHeight.toDouble(),
        backgroundColor: 0xFFFFFFFF,
      );
      if (rendered == null) {
        throw const PdfPageRenderFailure('render_cancelled_or_empty');
      }

      try {
        if (rendered.width != plan.outputWidth ||
            rendered.height != plan.outputHeight) {
          throw const PdfPageRenderFailure('render_dimension_mismatch');
        }
        final raster = rendered.createImageNF();
        final pngBytes = img.encodePng(raster);
        if (pngBytes.isEmpty) {
          throw const PdfPageRenderFailure('empty_render_output');
        }
        if (pngBytes.length > 64 * 1024 * 1024) {
          throw const PdfPageRenderFailure('encoded_derivative_too_large');
        }
        return PdfPageRenderResult(
          artifactId: artifact.id,
          pageNumber: pageNumber,
          sourceWidth: sourceWidth,
          sourceHeight: sourceHeight,
          sourceRotationDegrees: rotation,
          widthPixels: rendered.width,
          heightPixels: rendered.height,
          coordinateFrameVersion: pdfUnrotatedCoordinateFrameVersion,
          pngBytes: pngBytes,
        );
      } finally {
        rendered.dispose();
      }
    } on PdfPageRenderFailure {
      rethrow;
    } catch (_) {
      throw const PdfPageRenderFailure('pdf_render_failed');
    } finally {
      await document?.dispose();
    }
  }
}

class PdfPageRenderFailure implements Exception {
  const PdfPageRenderFailure(this.code);

  final String code;

  @override
  String toString() => 'PdfPageRenderFailure($code)';
}
