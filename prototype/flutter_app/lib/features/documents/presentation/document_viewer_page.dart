import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../l10n/app_localizations.dart';
import '../domain/document_artifact.dart';
import 'document_import_providers.dart';

class DocumentViewerPage extends ConsumerStatefulWidget {
  const DocumentViewerPage({required this.documentId, super.key});

  final String documentId;

  @override
  ConsumerState<DocumentViewerPage> createState() =>
      _DocumentViewerPageState();
}

class _DocumentViewerPageState extends ConsumerState<DocumentViewerPage> {
  final PdfViewerController _pdfController = PdfViewerController();
  int _quarterTurns = 0;

  @override
  Widget build(BuildContext context) {
    final artifactAsync =
        ref.watch(documentArtifactProvider(widget.documentId));
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: artifactAsync.when(
          loading: () => Text(l10n.documentLabel),
          error: (_, __) => Text(l10n.documentUnavailable),
          data: (artifact) => Text(
            artifact?.originalFileName ?? l10n.documentUnavailable,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        actions: [
          if (artifactAsync.whenOrNull(
                data: (artifact) => artifact?.mediaType,
              ) !=
              DocumentMediaType.pdf)
            IconButton(
              tooltip: l10n.rotateImage,
              onPressed: () => setState(
                () => _quarterTurns = (_quarterTurns + 1) % 4,
              ),
              icon: const Icon(Icons.rotate_right),
            ),
        ],
      ),
      body: artifactAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => _ViewerMessage(
          icon: Icons.error_outline,
          message: l10n.documentLoadFailed,
        ),
        data: (artifact) {
          if (artifact == null) {
            return _ViewerMessage(
              icon: Icons.description_outlined,
              message: l10n.documentUnavailable,
            );
          }
          return FutureBuilder<String>(
            future: ref
                .read(documentArtifactRepositoryProvider)
                .getOriginalPath(artifact.id),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _ViewerMessage(
                  icon: Icons.error_outline,
                  message: l10n.originalFileUnavailable,
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final path = snapshot.data!;
              if (artifact.mediaType == DocumentMediaType.pdf) {
                return _PdfViewerPanel(
                  path: path,
                  controller: _pdfController,
                  l10n: l10n,
                );
              }
              return ColoredBox(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: LayoutBuilder(
                  builder: (context, constraints) => InteractiveViewer(
                    minScale: 0.5,
                    maxScale: 8,
                    child: SizedBox(
                      width: constraints.maxWidth,
                      height: constraints.maxHeight,
                      child: RotatedBox(
                        quarterTurns: _quarterTurns,
                        child: Image.file(
                          File(path),
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) =>
                              _ViewerMessage(
                            icon: Icons.broken_image_outlined,
                            message: l10n.imageDisplayFailed,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _PdfViewerPanel extends StatelessWidget {
  const _PdfViewerPanel({
    required this.path,
    required this.controller,
    required this.l10n,
  });

  final String path;
  final PdfViewerController controller;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: PdfViewer.file(path, controller: controller),
        ),
        SafeArea(
          top: false,
          child: AnimatedBuilder(
            animation: controller,
            builder: (context, child) {
              final ready = controller.isReady;
              final page = controller.pageNumber ?? 1;
              final pageCount = ready ? controller.pageCount : 0;

              return Material(
                color: Theme.of(context).colorScheme.surface,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 2,
                    runSpacing: 0,
                    children: [
                      IconButton(
                        tooltip: l10n.previousPage,
                        onPressed: ready && page > 1
                            ? () => controller.goToPage(pageNumber: page - 1)
                            : null,
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Text(
                        '$page / $pageCount',
                        semanticsLabel: 'Page $page of $pageCount',
                      ),
                      IconButton(
                        tooltip: l10n.nextPage,
                        onPressed: ready && page < pageCount
                            ? () => controller.goToPage(pageNumber: page + 1)
                            : null,
                        icon: const Icon(Icons.chevron_right),
                      ),
                      IconButton(
                        tooltip: l10n.zoomOut,
                        onPressed: ready ? controller.zoomDown : null,
                        icon: const Icon(Icons.zoom_out),
                      ),
                      IconButton(
                        tooltip: l10n.zoomIn,
                        onPressed: ready ? controller.zoomUp : null,
                        icon: const Icon(Icons.zoom_in),
                      ),
                      IconButton(
                        tooltip: l10n.fitWidth,
                        onPressed: ready
                            ? () {
                                final matrix =
                                    controller.calcMatrixFitWidthForPage(
                                  pageNumber: page,
                                );
                                if (matrix != null) controller.goTo(matrix);
                              }
                            : null,
                        icon: const Icon(Icons.width_normal),
                      ),
                      IconButton(
                        tooltip: l10n.fitPage,
                        onPressed: ready
                            ? () {
                                final matrix = controller.calcMatrixForFit(
                                  pageNumber: page,
                                );
                                if (matrix != null) controller.goTo(matrix);
                              }
                            : null,
                        icon: const Icon(Icons.fit_screen),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ViewerMessage extends StatelessWidget {
  const _ViewerMessage({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 36),
              const SizedBox(height: 12),
              Text(message, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
}
