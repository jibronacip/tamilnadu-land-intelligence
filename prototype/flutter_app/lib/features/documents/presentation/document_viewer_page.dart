import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfrx/pdfrx.dart';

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
  int _quarterTurns = 0;

  @override
  Widget build(BuildContext context) {
    final artifactAsync =
        ref.watch(documentArtifactProvider(widget.documentId));

    return Scaffold(
      appBar: AppBar(
        title: artifactAsync.when(
          loading: () => const Text('Document'),
          error: (_, __) => const Text('Document unavailable'),
          data: (artifact) => Text(
            artifact?.originalFileName ?? 'Document unavailable',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Rotate image',
            onPressed: () => setState(() => _quarterTurns = (_quarterTurns + 1) % 4),
            icon: const Icon(Icons.rotate_right),
          ),
        ],
      ),
      body: artifactAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const _ViewerMessage(
          icon: Icons.error_outline,
          message: 'The document could not be loaded.',
        ),
        data: (artifact) {
          if (artifact == null) {
            return const _ViewerMessage(
              icon: Icons.description_outlined,
              message: 'This document is no longer available.',
            );
          }
          return FutureBuilder<String>(
            future: ref
                .read(documentArtifactRepositoryProvider)
                .getOriginalPath(artifact.id),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const _ViewerMessage(
                  icon: Icons.error_outline,
                  message: 'The original file is unavailable.',
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final file = File(snapshot.data!);
              if (artifact.mediaType == DocumentMediaType.pdf) {
                return PdfViewer.file(file);
              }
              return ColoredBox(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: Center(
                  child: InteractiveViewer(
                    minScale: 0.5,
                    maxScale: 8,
                    child: RotatedBox(
                      quarterTurns: _quarterTurns,
                      child: Image.file(
                        file,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) =>
                            const _ViewerMessage(
                          icon: Icons.broken_image_outlined,
                          message: 'This image could not be displayed.',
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
