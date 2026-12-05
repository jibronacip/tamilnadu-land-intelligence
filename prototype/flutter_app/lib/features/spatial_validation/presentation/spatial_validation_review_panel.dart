import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client_provider.dart';
import '../../../core/network/api_config.dart';
import '../../../features/auth/presentation/auth_providers.dart';
import '../../../features/cases/domain/land_case.dart';
import '../../../features/cases/presentation/case_api_providers.dart';
import '../../../features/spatial_validation/domain/spatial_validation_report.dart';
import '../../../features/spatial_validation/presentation/spatial_validation_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/app_theme.dart';
import '../../workspace/presentation/workspace_components.dart';

const _reviewRoles = {'owner', 'editor', 'reviewer'};

class SpatialValidationReviewPanel extends ConsumerStatefulWidget {
  const SpatialValidationReviewPanel({super.key});

  @override
  ConsumerState<SpatialValidationReviewPanel> createState() =>
      _SpatialValidationReviewPanelState();
}

class _SpatialValidationReviewPanelState
    extends ConsumerState<SpatialValidationReviewPanel> {
  String? _selectedCaseId;
  String? _selectedReportId;
  bool _busy = false;
  SpatialValidationReportImport? _pendingImport;
  String? _pendingFileName;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authSessionProvider);
    final config = ref.watch(apiConfigProvider);
    final configured = _isApiConfigured(config);

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PanelHeader(
            title: l10n.spatialReviewTitle,
            trailing: 'LIVE API',
          ),
          const SizedBox(height: 8),
          Text(
            l10n.spatialReviewIntro,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 11,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 14),
          if (!auth.isSignedIn)
            _Notice(
              icon: Icons.lock_outline_rounded,
              title: l10n.spatialReviewAuth,
              detail: l10n.spatialReviewAuthDetail,
            )
          else if (!configured)
            _Notice(
              icon: Icons.settings_outlined,
              title: l10n.spatialReviewConfig,
              detail: l10n.spatialReviewConfigDetail,
            )
          else
            _buildCases(l10n),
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

  Widget _buildCases(AppLocalizations l10n) {
    final casesAsync = ref.watch(casesProvider);
    return casesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => _InlineError(
        message: '${l10n.spatialReviewLoadError} $error',
        onRetry: () => ref.invalidate(casesProvider),
      ),
      data: (cases) {
        if (cases.isEmpty) {
          return _Notice(
            icon: Icons.folder_open_outlined,
            title: l10n.spatialReviewNoCases,
            detail: l10n.spatialReviewNoCasesDetail,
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
              decoration: InputDecoration(
                labelText: l10n.spatialReviewCase,
                border: const OutlineInputBorder(),
              ),
              items: [
                for (final item in cases)
                  DropdownMenuItem(
                    value: item.id,
                    child: Text(item.title, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: _busy
                  ? null
                  : (value) => setState(() {
                        _selectedCaseId = value;
                        _selectedReportId = null;
                        _pendingImport = null;
                        _pendingFileName = null;
                      }),
            ),
            const SizedBox(height: 8),
            Text(
              '${l10n.spatialReviewRole}: ${selectedCase.role}',
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            _buildImportSection(selectedCase, l10n),
            const SizedBox(height: 12),
            _buildReports(selectedCase, l10n),
          ],
        );
      },
    );
  }


  Widget _buildImportSection(LandCase selectedCase, AppLocalizations l10n) {
    final canRegister = const {'owner', 'editor'}.contains(selectedCase.role);
    final pending = _pendingImport;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.spatialImportTitle,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            l10n.spatialImportDescription,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 10,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _busy || !canRegister ? null : () => _pickReport(l10n),
            icon: const Icon(Icons.file_open_outlined, size: 17),
            label: Text(l10n.spatialImportChooseFile),
          ),
          if (!canRegister)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                l10n.spatialImportPermission,
                style: const TextStyle(color: AppColors.muted, fontSize: 10),
              ),
            ),
          if (pending != null) ...[
            const Divider(height: 20),
            Text(
              _pendingFileName ?? l10n.spatialImportSelected,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            _ImportMetadataLine(
              label: l10n.spatialReviewDataset,
              value: pending.datasetId,
            ),
            _ImportMetadataLine(
              label: l10n.spatialReviewOutcome,
              value: pending.outcome.replaceAll('_', ' '),
            ),
            _ImportMetadataLine(
              label: l10n.spatialReviewFeatures,
              value: '${pending.totalFeatures} · ${pending.validFeatures} ${l10n.spatialReviewValid} · ${pending.invalidFeatures} ${l10n.spatialReviewInvalid}',
            ),
            _ImportMetadataLine(
              label: l10n.spatialReviewChecksum,
              value: '${pending.sourceSha256.substring(0, 16)}…',
            ),
            if (pending.sourceTitle != null)
              _ImportMetadataLine(
                label: l10n.spatialReviewSourceTitle,
                value: pending.sourceTitle!,
              ),
            if (pending.sourceAuthority != null)
              _ImportMetadataLine(
                label: l10n.spatialReviewAuthority,
                value: pending.sourceAuthority!,
              ),
            const SizedBox(height: 10),
            Row(
              children: [
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                            _pendingImport = null;
                            _pendingFileName = null;
                          }),
                  child: Text(l10n.spatialImportCancel),
                ),
                const Spacer(),
                FilledButton.icon(
                  onPressed: _busy
                      ? null
                      : () => _registerReport(selectedCase.id, l10n),
                  icon: _busy
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.cloud_upload_outlined, size: 16),
                  label: Text(
                    _busy
                        ? l10n.spatialImportRegistering
                        : l10n.spatialImportRegister,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _pickReport(AppLocalizations l10n) async {
    try {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'Spatial validation report',
            extensions: ['json'],
            mimeTypes: ['application/json'],
          ),
        ],
      );
      if (file == null || !mounted) {
        return;
      }
      final fileLength = await file.length();
      if (fileLength > 900 * 1024) {
        throw const FormatException('The report exceeds the 900 KB import limit.');
      }
      final bytes = await file.readAsBytes();
      if (bytes.length > 900 * 1024) {
        throw const FormatException('The report exceeds the 900 KB import limit.');
      }
      final report = SpatialValidationReportImport.parseJson(utf8.decode(bytes));
      if (!mounted) {
        return;
      }
      setState(() {
        _pendingImport = report;
        _pendingFileName = file.name;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${l10n.spatialImportFailed} $error')),
      );
    }
  }

  Future<void> _registerReport(
    String caseId,
    AppLocalizations l10n,
  ) async {
    final report = _pendingImport;
    if (report == null) {
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(spatialValidationRepositoryProvider).registerReport(
            caseId: caseId,
            report: report,
          );
      if (!mounted) return;
      setState(() {
        _pendingImport = null;
        _pendingFileName = null;
      });
      ref.invalidate(spatialValidationReportsProvider(caseId));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.spatialImportRegistered)),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${l10n.spatialImportRegisterFailed} $error')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _buildReports(LandCase selectedCase, AppLocalizations l10n) {
    final reportsAsync =
        ref.watch(spatialValidationReportsProvider(selectedCase.id));
    return reportsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => _InlineError(
        message: '${l10n.spatialReviewLoadError} $error',
        onRetry: () =>
            ref.invalidate(spatialValidationReportsProvider(selectedCase.id)),
      ),
      data: (reports) {
        if (reports.isEmpty) {
          return _Notice(
            icon: Icons.fact_check_outlined,
            title: l10n.spatialReviewNoReports,
            detail: l10n.spatialReviewNoReportsDetail,
          );
        }
        final selectedId = reports.any((item) => item.id == _selectedReportId)
            ? _selectedReportId!
            : reports.first.id;
        final selectedReport =
            reports.firstWhere((item) => item.id == selectedId);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: selectedId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.spatialReviewReport,
                      border: const OutlineInputBorder(),
                    ),
                    items: [
                      for (final report in reports)
                        DropdownMenuItem(
                          value: report.id,
                          child: Text(
                            '${report.datasetId} · ${report.outcome.replaceAll('_', ' ')}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: _busy
                        ? null
                        : (value) => setState(() => _selectedReportId = value),
                  ),
                ),
                IconButton(
                  tooltip: l10n.spatialReviewRefresh,
                  onPressed: _busy
                      ? null
                      : () => ref.invalidate(
                            spatialValidationReportsProvider(selectedCase.id),
                          ),
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _ReportDetailView(
              key: ValueKey('${selectedCase.id}:${selectedReport.id}'),
              caseId: selectedCase.id,
              reportId: selectedReport.id,
              canReview: _reviewRoles.contains(selectedCase.role),
              busy: _busy,
              onBusyChanged: (value) => setState(() => _busy = value),
              onReviewSaved: () {
                ref.invalidate(spatialValidationReportDetailProvider((
                  caseId: selectedCase.id,
                  reportId: selectedReport.id,
                )));
                ref.invalidate(
                    spatialValidationReportsProvider(selectedCase.id));
              },
            ),
          ],
        );
      },
    );
  }
}

class _ReportDetailView extends ConsumerWidget {
  const _ReportDetailView({
    required this.caseId,
    required this.reportId,
    required this.canReview,
    required this.busy,
    required this.onBusyChanged,
    required this.onReviewSaved,
    super.key,
  });

  final String caseId;
  final String reportId;
  final bool canReview;
  final bool busy;
  final ValueChanged<bool> onBusyChanged;
  final VoidCallback onReviewSaved;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final key = (caseId: caseId, reportId: reportId);
    final detailAsync = ref.watch(spatialValidationReportDetailProvider(key));
    return detailAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(18),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => _InlineError(
        message: '${l10n.spatialReviewLoadError} $error',
        onRetry: () => ref.invalidate(spatialValidationReportDetailProvider(key)),
      ),
      data: (detail) {
        final summary = detail.summary;
        final invalid = detail.features.where((item) => item.status == 'invalid');
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _OutcomePill(outcome: summary.outcome),
                      Text(
                        '${summary.validFeatures} ${l10n.spatialReviewValid} · '
                        '${summary.invalidFeatures} ${l10n.spatialReviewInvalid}',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  Text(
                    '${l10n.spatialReviewChecksum}: ${summary.sourceSha256.substring(0, 12)}…',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 10,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${l10n.spatialReviewCreated}: ${_formatDate(summary.createdAt)}',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              '${l10n.spatialReviewFindings} (${invalid.length})',
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            if (invalid.isEmpty)
              _Notice(
                icon: Icons.check_circle_outline_rounded,
                title: l10n.spatialReviewNoInvalid,
                detail: l10n.spatialReviewNoInvalidDetail,
              )
            else
              for (final feature in invalid) ...[
                _FeatureReviewCard(
                  feature: feature,
                  events: detail.eventsFor(feature.featureId),
                  canReview: canReview,
                  busy: busy,
                  onReview: () => _openReview(
                    context,
                    ref,
                    l10n,
                    feature,
                  ),
                ),
                const SizedBox(height: 9),
              ],
            if (!canReview && invalid.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  l10n.spatialReviewReadOnly,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 10,
                  ),
                ),
              ),
            if (detail.limitations.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                l10n.spatialReviewLimitations,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 5),
              for (final limitation in detail.limitations)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    '• $limitation',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 10,
                      height: 1.4,
                    ),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }

  Future<void> _openReview(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    SpatialValidationFeature feature,
  ) async {
    final reason = TextEditingController();
    var decision = 'confirmed_issue';
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('${l10n.spatialReviewReview} · ${feature.featureId}'),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: decision,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: l10n.spatialReviewDecision,
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'confirmed_issue',
                      child: Text(l10n.spatialReviewConfirmedIssue),
                    ),
                    DropdownMenuItem(
                      value: 'source_data_check',
                      child: Text(l10n.spatialReviewSourceCheck),
                    ),
                    DropdownMenuItem(
                      value: 'not_actionable',
                      child: Text(l10n.spatialReviewNotActionable),
                    ),
                    DropdownMenuItem(
                      value: 'deferred',
                      child: Text(l10n.spatialReviewDeferred),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => decision = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reason,
                  minLines: 3,
                  maxLines: 5,
                  maxLength: 2000,
                  decoration: InputDecoration(
                    labelText: l10n.spatialReviewReason,
                    border: const OutlineInputBorder(),
                    helperText: l10n.spatialReviewReasonPrivacy,
                  ),
                  onChanged: (_) => setDialogState(() {}),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(l10n.spatialReviewCancel),
            ),
            FilledButton(
              onPressed: reason.text.trim().isEmpty || reason.text.length > 2000
                  ? null
                  : () => Navigator.pop(dialogContext, {
                        'decision': decision,
                        'reason': reason.text.trim(),
                      }),
              child: Text(l10n.spatialReviewSave),
            ),
          ],
        ),
      ),
    );
    reason.dispose();
    if (result == null || !context.mounted) return;

    onBusyChanged(true);
    try {
      await ref.read(spatialValidationRepositoryProvider).submitReview(
            caseId: caseId,
            reportId: reportId,
            featureId: feature.featureId,
            decision: result['decision']!,
            reason: result['reason']!,
          );
      onReviewSaved();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.spatialReviewSaved)),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${l10n.spatialReviewSaveFailed} $error')),
        );
      }
    } finally {
      onBusyChanged(false);
    }
  }
}

class _FeatureReviewCard extends StatelessWidget {
  const _FeatureReviewCard({
    required this.feature,
    required this.events,
    required this.canReview,
    required this.busy,
    required this.onReview,
  });

  final SpatialValidationFeature feature;
  final List<SpatialValidationReviewEvent> events;
  final bool canReview;
  final bool busy;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final latest = events.isEmpty ? null : events.last;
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
          Wrap(
            spacing: 8,
            runSpacing: 7,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                feature.featureId,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              _ReviewStatePill(label: latest?.decision ?? l10n.spatialReviewPending),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            feature.reason ?? l10n.spatialReviewNoReason,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 11,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            '${feature.geometryType ?? 'Geometry'} · SRID ${feature.srid ?? '—'}',
            style: const TextStyle(color: AppColors.muted, fontSize: 10),
          ),
          if (events.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              l10n.spatialReviewHistory,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
            for (final event in events)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  '${event.decision.replaceAll('_', ' ')} · '
                  '${_formatDate(event.createdAt)}\n${event.reason}',
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 10,
                    height: 1.4,
                  ),
                ),
              ),
          ],
          if (canReview) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton(
                onPressed: busy ? null : onReview,
                child: Text(l10n.spatialReviewReview),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _OutcomePill extends StatelessWidget {
  const _OutcomePill({required this.outcome});
  final String outcome;

  @override
  Widget build(BuildContext context) {
    final warning = outcome == 'review_required' || outcome == 'blocked';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: warning ? AppColors.amberSoft : AppColors.mint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        outcome.replaceAll('_', ' ').toUpperCase(),
        style: TextStyle(
          color: warning ? const Color(0xFF79531B) : AppColors.forest,
          fontSize: 9,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _ReviewStatePill extends StatelessWidget {
  const _ReviewStatePill({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.canvas,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          label.replaceAll('_', ' '),
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 9,
            fontWeight: FontWeight.w800,
          ),
        ),
      );
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: AppColors.canvas,
          borderRadius: BorderRadius.circular(12),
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
                ],
              ),
            ),
          ],
        ),
      );
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: AppColors.red, fontSize: 11),
            ),
          ),
          IconButton(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      );
}

String _formatDate(DateTime value) {
  final local = value.toLocal();
  final month = local.month.toString().padLeft(2, '0');
  final day = local.day.toString().padLeft(2, '0');
  return '${local.year}-$month-$day';
}

class _ImportMetadataLine extends StatelessWidget {
  const _ImportMetadataLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 112,
              child: Text(
                label,
                style: const TextStyle(color: AppColors.muted, fontSize: 10),
              ),
            ),
            Expanded(
              child: Text(
                value,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
}
