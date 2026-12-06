import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_config.dart';
import '../../../core/network/api_client_provider.dart';
import '../../../features/auth/presentation/auth_providers.dart';
import '../../../features/cases/domain/land_case.dart';
import '../../../features/cases/presentation/case_api_providers.dart';
import '../../../features/documents/domain/document_extraction.dart';
import '../../../features/documents/domain/document_field_comparison.dart';
import '../../../features/documents/domain/reviewed_document_field.dart';
import '../../../features/documents/presentation/reviewed_document_fields_provider.dart';
import '../../../theme/app_theme.dart';
import 'workspace_components.dart';

class LiveDocumentComparisonPanel extends ConsumerStatefulWidget {
  const LiveDocumentComparisonPanel({super.key});

  @override
  ConsumerState<LiveDocumentComparisonPanel> createState() =>
      _LiveDocumentComparisonPanelState();
}

class _LiveDocumentComparisonPanelState
    extends ConsumerState<LiveDocumentComparisonPanel> {
  String? _selectedCaseId;

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authSessionProvider);
    final config = ref.watch(apiConfigProvider);
    final configured = _isApiConfigured(config);

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PanelHeader(
            title: 'Live document comparison',
            trailing: 'CASE-SCOPED · SOURCE-LINKED',
          ),
          const SizedBox(height: 8),
          const Text(
            'Compare human-reviewed values from available case documents. Differences are review flags, not findings about ownership, fraud or legal effect.',
            style: TextStyle(color: AppColors.muted, fontSize: 11, height: 1.5),
          ),
          const SizedBox(height: 14),
          if (!auth.isSignedIn)
            const _ComparisonNotice(
              icon: Icons.lock_outline_rounded,
              title: 'Sign in to compare case documents',
              detail:
                  'Live comparisons use private case documents and are unavailable in demo mode.',
            )
          else if (!configured)
            const _ComparisonNotice(
              icon: Icons.settings_outlined,
              title: 'API connection is not configured',
              detail:
                  'Configure the HTTPS API and identity provider to load reviewed case fields.',
            )
          else
            _buildCases(),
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

  Widget _buildCases() {
    final casesAsync = ref.watch(casesProvider);
    return casesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => _ComparisonNotice(
        icon: Icons.error_outline_rounded,
        title: 'Could not load cases',
        detail: '$error',
        action: () => ref.invalidate(casesProvider),
      ),
      data: (cases) {
        if (cases.isEmpty) {
          return const _ComparisonNotice(
            icon: Icons.folder_open_outlined,
            title: 'No case workspaces found',
            detail:
                'Create a case and add available source documents before comparing fields.',
          );
        }
        final selectedId = cases.any((item) => item.id == _selectedCaseId)
            ? _selectedCaseId!
            : cases.first.id;
        final selectedCase = cases.firstWhere((item) => item.id == selectedId);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButtonFormField<String>(
              initialValue: selectedId,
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
              onChanged: (value) => setState(() => _selectedCaseId = value),
            ),
            const SizedBox(height: 12),
            Text(
              'Your role: ${selectedCase.role}',
              style: const TextStyle(color: AppColors.muted, fontSize: 10),
            ),
            const SizedBox(height: 12),
            _buildComparisons(selectedCase),
          ],
        );
      },
    );
  }

  Widget _buildComparisons(LandCase selectedCase) {
    final fieldsAsync = ref.watch(
      reviewedDocumentFieldsProvider(selectedCase.id),
    );
    return fieldsAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(18),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => _ComparisonNotice(
        icon: Icons.error_outline_rounded,
        title: 'Could not load document fields',
        detail: '$error',
        action: () =>
            ref.invalidate(reviewedDocumentFieldsProvider(selectedCase.id)),
      ),
      data: (fields) {
        final comparisons = DocumentFieldComparison.build(fields);
        final structuredCount = fields
            .where(
              (field) =>
                  comparableDocumentFieldKeys.containsKey(field.fieldKey),
            )
            .length;
        final genericCount = fields.length - structuredCount;
        if (comparisons.isEmpty) {
          return _ComparisonNotice(
            icon: Icons.compare_arrows_rounded,
            title: 'No structured comparison fields yet',
            detail: fields.isEmpty
                ? 'No completed OCR fields are available in this case. Upload and process source documents, then review their extracted fields.'
                : '$genericCount OCR text region(s) are available, but they are not classified as owner, survey, extent or registration fields. The app will not guess their meaning. Semantic field extraction is the next dependency for automated comparisons.',
            action: () =>
                ref.invalidate(reviewedDocumentFieldsProvider(selectedCase.id)),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${comparisons.length} field group(s) · ${fields.length} extracted region(s)',
              style: const TextStyle(color: AppColors.muted, fontSize: 10),
            ),
            const SizedBox(height: 10),
            for (final comparison in comparisons) ...[
              _ComparisonGroup(comparison: comparison, caseId: selectedCase.id),
              const SizedBox(height: 10),
            ],
            if (genericCount > 0)
              Text(
                '$genericCount unclassified OCR region(s) are excluded from field comparison.',
                style: const TextStyle(color: AppColors.muted, fontSize: 10),
              ),
          ],
        );
      },
    );
  }
}

class _ComparisonGroup extends StatelessWidget {
  const _ComparisonGroup({required this.comparison, required this.caseId});

  final DocumentFieldComparison comparison;
  final String caseId;

  @override
  Widget build(BuildContext context) {
    final status = comparison.hasUnreviewed
        ? 'Needs review'
        : comparison.hasDifference
        ? 'Values differ'
        : comparison.hasMultipleSources
        ? 'Values align'
        : 'One source';
    final tone = comparison.hasUnreviewed || comparison.hasDifference
        ? StatusTone.warning
        : comparison.hasMultipleSources
        ? StatusTone.success
        : StatusTone.neutral;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  comparison.label,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              StatusPill(label: status, tone: tone),
            ],
          ),
          const SizedBox(height: 9),
          for (final source in comparison.sources) ...[
            _ComparisonSource(source: source, caseId: caseId),
            if (source != comparison.sources.last) const Divider(height: 18),
          ],
          if (comparison.hasDifference)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'The reviewed values differ. Check the source records and record your assessment separately.',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 10,
                  height: 1.4,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ComparisonSource extends StatelessWidget {
  const _ComparisonSource({required this.source, required this.caseId});

  final ReviewedDocumentField source;
  final String caseId;

  String _reviewStatus(ReviewedDocumentField field) =>
      switch (field.reviewAction) {
        null => 'Not reviewed',
        FieldReviewAction.confirmed => 'Confirmed',
        FieldReviewAction.corrected => 'Corrected',
        FieldReviewAction.rejected => 'Rejected',
        FieldReviewAction.unreadable => 'Unreadable',
      };

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          source.documentName,
          style: const TextStyle(
            color: AppColors.ink,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          source.isReviewed ? source.reviewedValueText : source.rawText,
          style: const TextStyle(color: AppColors.ink, fontSize: 12),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Text(
                'Page ${source.pageNumber} · ${_reviewStatus(source)}',
                style: const TextStyle(color: AppColors.muted, fontSize: 9),
              ),
            ),
            TextButton.icon(
              onPressed: () => context.push(
                '/cases/$caseId/documents/${source.documentVersionId}/extractions',
              ),
              icon: const Icon(Icons.open_in_new_rounded, size: 13),
              label: const Text('Open source'),
            ),
          ],
        ),
        if (source.isReviewed && source.rawText != source.reviewedValueText)
          Text(
            'Original OCR: ${source.rawText}',
            style: const TextStyle(color: AppColors.muted, fontSize: 9),
          ),
      ],
    );
  }
}

class _ComparisonNotice extends StatelessWidget {
  const _ComparisonNotice({
    required this.icon,
    required this.title,
    required this.detail,
    this.action,
  });

  final IconData icon;
  final String title;
  final String detail;
  final VoidCallback? action;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.canvas,
      borderRadius: BorderRadius.circular(13),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.forest, size: 19),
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
              if (action != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: action,
                    child: const Text('Retry'),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}
