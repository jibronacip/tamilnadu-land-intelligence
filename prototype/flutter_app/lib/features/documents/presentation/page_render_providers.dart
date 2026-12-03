import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/image_page_renderer.dart';
import '../data/local_rendered_page_repository.dart';
import '../data/pdfrx_page_renderer.dart';
import '../domain/document_artifact.dart';
import '../domain/document_import_repository.dart';
import '../domain/rendered_page_derivative.dart';
import '../domain/rendered_page_repository.dart';
import 'document_import_providers.dart';

final renderedPageRepositoryProvider = Provider<RenderedPageRepository>(
  (ref) => LocalRenderedPageRepository(),
);

final pdfPageRendererProvider = Provider<PdfPageRenderer>(
  (ref) => PdfPageRenderer(),
);

final imagePageRendererProvider = Provider<ImagePageRenderer>(
  (ref) => ImagePageRenderer(),
);

final renderPdfPageProvider = Provider<RenderPdfPageService>(
  (ref) => RenderPdfPageService(
    renderer: ref.watch(pdfPageRendererProvider),
    renderedPageRepository: ref.watch(renderedPageRepositoryProvider),
    documentRepository: ref.watch(documentArtifactRepositoryProvider),
  ),
);

final renderImagePageProvider = Provider<RenderImagePageService>(
  (ref) => RenderImagePageService(
    renderer: ref.watch(imagePageRendererProvider),
    renderedPageRepository: ref.watch(renderedPageRepositoryProvider),
    documentRepository: ref.watch(documentArtifactRepositoryProvider),
  ),
);

class RenderImagePageService {
  const RenderImagePageService({
    required this.renderer,
    required this.renderedPageRepository,
    required this.documentRepository,
  });

  final ImagePageRenderer renderer;
  final RenderedPageRepository renderedPageRepository;
  final DocumentArtifactRepository documentRepository;

  Future<RenderedPageDerivative> renderAndStore({
    required String artifactId,
  }) async {
    final artifacts = await documentRepository.getAll();
    DocumentArtifact? artifact;
    for (final item in artifacts) {
      if (item.id == artifactId) {
        artifact = item;
        break;
      }
    }
    if (artifact == null) {
      throw const ImagePageRenderFailure('document_not_found');
    }
    final path = await documentRepository.getOriginalPath(artifactId);
    final rendered = await renderer.render(
      artifact: artifact,
      originalPath: path,
    );
    return renderedPageRepository.save(
      artifactId: rendered.artifactId,
      pageNumber: rendered.pageNumber,
      widthPixels: rendered.widthPixels,
      heightPixels: rendered.heightPixels,
      sourceWidth: rendered.sourceWidth,
      sourceHeight: rendered.sourceHeight,
      sourceUnit: DocumentPageUnit.imagePixel.name,
      sourceRotationDegrees: 0,
      coordinateFrameVersion: rendered.coordinateFrameVersion,
      pngBytes: rendered.pngBytes,
    );
  }
}

class RenderPdfPageService {
  const RenderPdfPageService({
    required this.renderer,
    required this.renderedPageRepository,
    required this.documentRepository,
  });

  final PdfPageRenderer renderer;
  final RenderedPageRepository renderedPageRepository;
  final DocumentArtifactRepository documentRepository;

  Future<RenderedPageDerivative> renderAndStore({
    required String artifactId,
    required int pageNumber,
  }) async {
    final artifacts = await documentRepository.getAll();
    DocumentArtifact? artifact;
    for (final item in artifacts) {
      if (item.id == artifactId) {
        artifact = item;
        break;
      }
    }
    if (artifact == null) {
      throw const PdfPageRenderFailure('document_not_found');
    }
    final path = await documentRepository.getOriginalPath(artifactId);
    final rendered = await renderer.render(
      artifact: artifact,
      originalPath: path,
      pageNumber: pageNumber,
    );
    return renderedPageRepository.save(
      artifactId: rendered.artifactId,
      pageNumber: rendered.pageNumber,
      widthPixels: rendered.widthPixels,
      heightPixels: rendered.heightPixels,
      sourceWidth: rendered.sourceWidth,
      sourceHeight: rendered.sourceHeight,
      sourceUnit: DocumentPageUnit.pdfPoint.name,
      sourceRotationDegrees: rendered.sourceRotationDegrees,
      coordinateFrameVersion: rendered.coordinateFrameVersion,
      pngBytes: rendered.pngBytes,
    );
  }
}
