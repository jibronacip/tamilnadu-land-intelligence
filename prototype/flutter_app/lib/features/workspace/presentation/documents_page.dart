import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../../theme/app_theme.dart';
import '../../documents/domain/document_artifact.dart';
import '../../documents/domain/document_import_repository.dart';
import '../../documents/presentation/document_import_providers.dart';
import '../../documents/presentation/document_providers.dart';
import 'workspace_components.dart';

class DocumentsPage extends ConsumerStatefulWidget {
  const DocumentsPage({super.key});

  @override
  ConsumerState<DocumentsPage> createState() => _DocumentsPageState();
}

class _DocumentsPageState extends ConsumerState<DocumentsPage> {
  bool _isImporting = false;

  Future<void> _importDocument() async {
    if (_isImporting) return;
    setState(() => _isImporting = true);
    final l10n = AppLocalizations.of(context);

    try {
      final artifact = await ref
          .read(documentImportServiceProvider)
          .pickAndImport(caseId: 'demo-case-001');
      if (!mounted || artifact == null) return;

      ref.invalidate(importedDocumentsProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.documentImported)),
      );
    } on DocumentImportFailure catch (error) {
      if (!mounted) return;
      final message = switch (error.code) {
        'file_too_large' || 'file_size_changed' => l10n.documentTooLarge,
        'unsupported_or_invalid_file' => l10n.unsupportedDocument,
        _ => l10n.documentImportFailed,
      };
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.documentImportFailed)),
      );
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final documentsAsync = ref.watch(documentsProvider);
    final importedAsync = ref.watch(importedDocumentsProvider);

    return PageScroll(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageIntro(
            eyebrow: l10n.caseFiles,
            title: l10n.documents,
            subtitle: l10n.documentsIntro,
          ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.forestDark,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.buildEvidenceFile,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.addClearScan,
                        style: const TextStyle(
                          color: Color(0xFFB9D2C8),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton.filled(
                  onPressed: _isImporting ? null : _importDocument,
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.lime,
                    foregroundColor: AppColors.forestDark,
                  ),
                  icon: _isImporting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.add_rounded),
                  tooltip: l10n.importDocument,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SectionHeading(
            title: l10n.importedDocuments,
            subtitle: l10n.openDocument,
          ),
          const SizedBox(height: 12),
          Panel(
            child: importedAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 18),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (_, __) => Text(l10n.documentImportFailed),
              data: (artifacts) {
                if (artifacts.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    child: Text(
                      l10n.noImportedDocuments,
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  );
                }
                return Column(
                  children: [
                    for (var i = 0; i < artifacts.length; i++) ...[
                      _ImportedDocumentRow(
                        artifact: artifacts[i],
                        onTap: () =>
                            context.push('/document/${artifacts[i].id}'),
                      ),
                      if (i != artifacts.length - 1)
                        const Divider(height: 1),
                    ],
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 22),
          SectionHeading(
            title: l10n.uploadedRecords,
            subtitle: l10n.syntheticSampleDocs,
          ),
          const SizedBox(height: 12),
          Panel(
            child: documentsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, stackTrace) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.documentsLoadError,
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.checkConnection,
                    style: const TextStyle(color: AppColors.muted),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => ref.invalidate(documentsProvider),
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(l10n.retry),
                  ),
                ],
              ),
              data: (documents) {
                if (documents.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      l10n.noDocuments,
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  );
                }

                return Column(
                  children: [
                    for (var i = 0; i < documents.length; i++) ...[
                      DocumentRow(document: documents[i]),
                      if (i != documents.length - 1)
                        const Divider(height: 1),
                    ],
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 18),
          const Disclaimer(),
        ],
      ),
    );
  }
}

class _ImportedDocumentRow extends StatelessWidget {
  const _ImportedDocumentRow({
    required this.artifact,
    required this.onTap,
  });

  final DocumentArtifact artifact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final extension = switch (artifact.mediaType) {
      DocumentMediaType.pdf => 'PDF',
      DocumentMediaType.jpeg => 'JPEG',
      DocumentMediaType.png => 'PNG',
      DocumentMediaType.webp => 'WEBP',
    };

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 4),
      leading: Container(
        width: 42,
        height: 46,
        decoration: BoxDecoration(
          color: AppColors.mint,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          artifact.mediaType == DocumentMediaType.pdf
              ? Icons.picture_as_pdf_outlined
              : Icons.image_outlined,
          color: AppColors.forest,
        ),
      ),
      title: Text(
        artifact.originalFileName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 13,
          color: AppColors.ink,
        ),
      ),
      subtitle: Text(
        '$extension · ${(artifact.byteLength / (1024 * 1024)).toStringAsFixed(2)} MB',
        style: const TextStyle(fontSize: 11, color: AppColors.muted),
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}
