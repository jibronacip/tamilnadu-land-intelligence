import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client_provider.dart';
import '../../../core/network/api_config.dart';
import '../../../features/auth/presentation/auth_providers.dart';
import '../../../features/cases/domain/land_case.dart';
import '../../../features/cases/presentation/case_api_providers.dart';
import '../../../features/documents/data/api_document_repository.dart';
import '../../../features/documents/domain/document_import_repository.dart';
import '../../../features/documents/presentation/document_api_providers.dart';
import '../../../features/documents/presentation/document_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/app_theme.dart';
import 'workspace_components.dart';

class DocumentsPage extends ConsumerStatefulWidget {
  const DocumentsPage({super.key});

  @override
  ConsumerState<DocumentsPage> createState() => _DocumentsPageState();
}

class _DocumentsPageState extends ConsumerState<DocumentsPage> {
  String? _selectedCaseId;
  bool _isImporting = false;

  Future<void> _importDocument(String caseId) async {
    if (_isImporting) return;
    setState(() => _isImporting = true);
    try {
      final result = await ref
          .read(documentUploadServiceProvider)
          .pickAndUpload(caseId: caseId);
      if (!mounted || result == null) return;
      ref.invalidate(caseDocumentsProvider(caseId));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Upload received. The document will become available after its security scan.',
          ),
        ),
      );
    } on DocumentImportFailure catch (error) {
      if (!mounted) return;
      final message = switch (error.code) {
        'file_too_large' => 'The file exceeds the 50 MB upload limit.',
        'empty_file' => 'The selected file is empty.',
        'unsupported_or_invalid_file' => 'Choose a PDF, JPEG or PNG document.',
        _ => 'The document could not be uploaded.',
      };
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Upload failed: $error')));
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final demoDocumentsAsync = ref.watch(documentsProvider);
    final auth = ref.watch(authSessionProvider);
    final apiConfig = ref.watch(apiConfigProvider);
    final configured = _isApiConfigured(apiConfig);
    final casesAsync = auth.isSignedIn && configured
        ? ref.watch(casesProvider)
        : null;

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
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.forestDark,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.verified_user_outlined,
                  color: AppColors.lime,
                  size: 28,
                ),
                const SizedBox(width: 14),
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
                      const Text(
                        'Upload case documents securely. Files stay quarantined until the malware scan passes.',
                        style: TextStyle(
                          color: Color(0xFFB9D2C8),
                          fontSize: 12,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeading(
            title: 'Your case documents',
            subtitle: 'Private uploads and extraction review',
          ),
          const SizedBox(height: 12),
          Panel(
            child: !auth.isSignedIn
                ? const _AccessNotice(
                    title: 'Sign in to manage case documents',
                    detail:
                        'Live uploads are disabled in demo mode. Sign in with your configured account to access your cases.',
                    icon: Icons.lock_outline_rounded,
                  )
                : !configured
                ? const _AccessNotice(
                    title: 'API connection is not configured',
                    detail:
                        'Set API_BASE_URL and configure the identity provider before uploading private case documents.',
                    icon: Icons.settings_outlined,
                  )
                : casesAsync!.when(
                    loading: () => const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                    error: (error, _) => _InlineMessage(
                      message: 'Could not load your cases: $error',
                      actionLabel: 'Retry',
                      onAction: () => ref.invalidate(casesProvider),
                    ),
                    data: _buildCaseWorkspace,
                  ),
          ),
          const SizedBox(height: 22),
          SectionHeading(
            title: l10n.uploadedRecords,
            subtitle: l10n.syntheticSampleDocs,
          ),
          const SizedBox(height: 12),
          Panel(
            child: demoDocumentsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (_, _) => Text(l10n.documentsLoadError),
              data: (documents) {
                if (documents.isEmpty) {
                  return Text(
                    l10n.noDocuments,
                    style: const TextStyle(color: AppColors.muted),
                  );
                }
                return Column(
                  children: [
                    for (var i = 0; i < documents.length; i++) ...[
                      DocumentRow(document: documents[i]),
                      if (i != documents.length - 1) const Divider(height: 1),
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

  bool _isApiConfigured(ApiConfig config) {
    try {
      config.baseUri;
      return true;
    } on ApiConfigurationException {
      return false;
    }
  }

  Widget _buildCaseWorkspace(List<LandCase> cases) {
    if (cases.isEmpty) {
      return const _AccessNotice(
        title: 'No case workspaces found',
        detail: 'Create a case before uploading a property document.',
        icon: Icons.folder_open_outlined,
      );
    }
    final selectedCase = cases.firstWhere(
      (item) => item.id == _selectedCaseId,
      orElse: () => cases.first,
    );
    final canUpload = const {'owner', 'editor'}.contains(selectedCase.role);
    final documentsAsync = ref.watch(caseDocumentsProvider(selectedCase.id));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          initialValue: selectedCase.id,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Case workspace',
            border: OutlineInputBorder(),
          ),
          items: [
            for (final item in cases)
              DropdownMenuItem(
                value: item.id,
                child: Text(item.title, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: _isImporting
              ? null
              : (value) => setState(() => _selectedCaseId = value),
        ),
        const SizedBox(height: 8),
        Text(
          'Your case role: ${selectedCase.role}',
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Documents',
                style: TextStyle(
                  color: AppColors.ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Refresh documents',
              onPressed: _isImporting
                  ? null
                  : () =>
                        ref.invalidate(caseDocumentsProvider(selectedCase.id)),
              icon: const Icon(Icons.refresh_rounded),
            ),
            FilledButton.icon(
              onPressed: !canUpload || _isImporting
                  ? null
                  : () => _importDocument(selectedCase.id),
              icon: _isImporting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.upload_file_rounded, size: 17),
              label: Text(_isImporting ? 'Uploading' : 'Upload'),
            ),
          ],
        ),
        if (!canUpload)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(
              'Your role is read-only for document uploads.',
              style: TextStyle(color: AppColors.muted, fontSize: 11),
            ),
          ),
        documentsAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => _InlineMessage(
            message: 'Could not load documents: $error',
            actionLabel: 'Retry',
            onAction: () =>
                ref.invalidate(caseDocumentsProvider(selectedCase.id)),
          ),
          data: (documents) {
            if (documents.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 18),
                child: Text(
                  'No documents have been uploaded to this case.',
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              );
            }
            return Column(
              children: [
                for (var i = 0; i < documents.length; i++) ...[
                  _CaseDocumentRow(
                    document: documents[i],
                    onTap: documents[i].isAvailable
                        ? () => context.push(
                            '/cases/${selectedCase.id}/documents/${documents[i].documentVersionId}/extractions',
                          )
                        : null,
                  ),
                  if (i != documents.length - 1) const Divider(height: 1),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _CaseDocumentRow extends StatelessWidget {
  const _CaseDocumentRow({required this.document, required this.onTap});

  final CaseDocument document;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final securityStatus = switch (document.malwareScanStatus) {
      'clean' => l10n.documentSecurityScanPassed,
      'pending' => l10n.documentSecurityScanPending,
      _ => l10n.documentSecurityUnavailable,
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
    final icon = document.mediaType == 'application/pdf'
        ? Icons.picture_as_pdf_outlined
        : Icons.image_outlined;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 4),
      leading: Container(
        width: 42,
        height: 46,
        decoration: BoxDecoration(
          color: AppColors.mint,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: AppColors.forest),
      ),
      title: Text(
        document.originalFilename,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: AppColors.ink,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(
        '$securityStatus · $extractionStatus · ${(document.byteSize / (1024 * 1024)).toStringAsFixed(2)} MB',
        style: const TextStyle(color: AppColors.muted, fontSize: 10),
      ),
      trailing: Icon(
        document.isAvailable
            ? Icons.chevron_right_rounded
            : Icons.hourglass_top,
        color: AppColors.muted,
      ),
      onTap: onTap,
    );
  }
}

class _AccessNotice extends StatelessWidget {
  const _AccessNotice({
    required this.title,
    required this.detail,
    required this.icon,
  });

  final String title;
  final String detail;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.forest, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                detail,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 11,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _InlineMessage extends StatelessWidget {
  const _InlineMessage({
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          message,
          style: const TextStyle(color: AppColors.muted, fontSize: 11),
        ),
      ),
      TextButton(onPressed: onAction, child: Text(actionLabel)),
    ],
  );
}
