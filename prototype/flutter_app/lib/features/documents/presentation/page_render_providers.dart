import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local_rendered_page_repository.dart';
import '../data/pdfrx_page_renderer.dart';
import '../domain/rendered_page_derivative.dart';
import '../domain/rendered_page_repository.dart';
import 'document_import_providers.dart';

final renderedPageRepositoryProvider = Provider<RenderedPageRepository>(
  (ref) => LocalRenderedPageRepository(),
);

final pdfPageRendererProvider = Provider<PdfPageRenderer>(
  (ref) => PdfPageRenderer(),
);

final renderPdfPageProvider = Provider<RenderPdfPageService>(
  (ref) => RenderPdfPageService(
    renderer: ref.watch(pdfPageRendererProvider),
    renderedPageRepository: ref.watch(renderedPageRepositoryProvider),
    documentRepository: ref.watch(documentArtifactRepositoryProvider),
  ),
);

class RenderPdfPageService {
  const RenderPdfPageService({
    required this.renderer,
    required this.renderedPageRepository,
    required this.documentRepository,
  });

  final PdfPageRenderer renderer;
  final RenderedPageRepository renderedPageRepository;
  final dynamic documentRepository;

  Future<RenderedPageDerivative> renderAndStore({
    required String artifactId,
    required int pageNumber,
  }) async {
    final artifact = await documentRepository.getAll().then(
          (items) => items.where((item) => item.id == artifactId).firstOrNull,
        );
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
