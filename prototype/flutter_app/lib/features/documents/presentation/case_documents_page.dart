import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../cases/presentation/case_api_providers.dart';
import '../data/api_document_repository.dart';
import '../domain/document_import_repository.dart';
import 'document_api_providers.dart';
import 'reviewed_document_fields_provider.dart';

class CaseDocumentsPage extends ConsumerStatefulWidget {
  const CaseDocumentsPage({required this.caseId, super.key});

  final String caseId;

  @override
  ConsumerState<CaseDocumentsPage> createState() => _CaseDocumentsPageState();
}

class _CaseDocumentsPageState extends ConsumerState<CaseDocumentsPage> {
  bool _isUploading = false;

  Future<void> _uploadDocument() async {
    if (_isUploading) return;
    setState(() => _isUploading = true);
    final l10n = AppLocalizations.of(context);

    try {
      final result = await ref
          .read(documentUploadServiceProvider)
          .pickAndUpload(caseId: widget.caseId);
      if (!mounted || result == null) return;

      ref.invalidate(caseDocumentsProvider(widget.caseId));
      ref.invalidate(reviewedDocumentFieldsProvider(widget.caseId));
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.uploadReceived)));
    } on DocumentImportFailure catch (error) {
      if (!mounted) return;
      final message = switch (error.code) {
        'file_too_large' => l10n.documentTooLarge,
        'unsupported_or_invalid_file' => l10n.unsupportedDocument,
        'empty_file' => l10n.uploadFailed,
        _ => l10n.uploadFailed,
      };
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.uploadFailed)));
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authSessionProvider);
    final authService = ref.watch(cognitoAuthServiceProvider);

    if (!authService.isConfigured || !auth.isSignedIn) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.caseDocuments)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              authService.isConfigured
                  ? l10n.liveCasesRequireSignIn
                  : l10n.cognitoSetupRequired,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final caseDetails = ref.watch(caseDetailProvider(widget.caseId));
    final documents = ref.watch(caseDocumentsProvider(widget.caseId));
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.caseDocuments),
        actions: [
          IconButton(
            tooltip: l10n.retry,
            onPressed: () =>
                ref.invalidate(caseDocumentsProvider(widget.caseId)),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: caseDetails.when(
        data: (caseItem) => ['owner', 'editor'].contains(caseItem.role)
            ? FloatingActionButton.extended(
                onPressed: _isUploading ? null : _uploadDocument,
                icon: _isUploading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.upload_file_rounded),
                label: Text(
                  _isUploading ? l10n.uploadingDocument : l10n.uploadDocument,
                ),
              )
            : null,
        loading: () => null,
        error: (error, stack) => null,
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(caseDocumentsProvider(widget.caseId));
          await ref.read(caseDocumentsProvider(widget.caseId).future);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
          children: [
            Text(
              l10n.caseDocumentsIntro,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            caseDetails.when(
              data: (caseItem) => caseItem.role == 'viewer'
                  ? Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        l10n.viewerReadOnly,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    )
                  : const SizedBox.shrink(),
              loading: () => const SizedBox.shrink(),
              error: (error, stack) => const SizedBox.shrink(),
            ),
            documents.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(36),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, stack) => Column(
                children: [
                  Text(l10n.documentsLoadError),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () =>
                        ref.invalidate(caseDocumentsProvider(widget.caseId)),
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(l10n.retry),
                  ),
                ],
              ),
              data: (items) {
                if (items.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      children: [
                        const Icon(Icons.folder_open_outlined, size: 42),
                        const SizedBox(height: 12),
                        Text(l10n.noCaseDocuments, textAlign: TextAlign.center),
                      ],
                    ),
                  );
                }
                return Column(
                  children: [
                    for (final document in items)
                      _CaseDocumentCard(
                        document: document,
                        onOpen: document.isAvailable
                            ? () => context.push(
                                '/cases/${widget.caseId}/documents/'
                                '${document.documentVersionId}/extractions',
                              )
                            : null,
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _CaseDocumentCard extends StatelessWidget {
  const _CaseDocumentCard({required this.document, required this.onOpen});

  final CaseDocument document;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final status = switch (document.malwareScanStatus) {
      'rejected' => l10n.documentRejectedStatus,
      _ => switch (document.lifecycleStatus) {
        'deletion_pending' => l10n.documentDeletionPendingStatus,
        _ when document.isAvailable => l10n.documentAvailableStatus,
        _ => l10n.documentPendingStatus,
      },
    };
    final extractionStatus = switch (document.ocrProcessingStatus) {
      'queued' => l10n.ocrQueuedStatus,
      'processing' => l10n.ocrProcessingStatus,
      'succeeded' => l10n.ocrSucceededStatus,
      'partial' => l10n.ocrPartialStatus,
      'failed' => l10n.ocrFailedStatus,
      'skipped' => l10n.ocrSkippedStatus,
      _ => l10n.ocrWaitingForScanStatus,
    };
    final sizeMb = document.byteSize / (1024 * 1024);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          child: Icon(
            document.mediaType == 'application/pdf'
                ? Icons.picture_as_pdf_outlined
                : Icons.image_outlined,
          ),
        ),
        title: Text(
          document.originalFilename,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            '${sizeMb.toStringAsFixed(2)} MB · $status · $extractionStatus',
          ),
        ),
        trailing: Icon(
          onOpen == null
              ? Icons.hourglass_empty_rounded
              : Icons.chevron_right_rounded,
        ),
        onTap: onOpen,
      ),
    );
  }
}
