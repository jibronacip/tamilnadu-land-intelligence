import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../cases/presentation/case_api_providers.dart';
import '../../documents/presentation/reviewed_document_fields_provider.dart';
import '../domain/natham_investigation.dart';
import 'natham_investigation_providers.dart';

class NathamInvestigationPage extends ConsumerWidget {
  const NathamInvestigationPage({required this.caseId, super.key});

  final String caseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    if (!ref.watch(authSessionProvider).isSignedIn) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.nathamInvestigation)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(l10n.liveCasesRequireSignIn),
          ),
        ),
      );
    }

    final investigations = ref.watch(nathamInvestigationsProvider(caseId));
    final caseDetails = ref.watch(caseDetailProvider(caseId));
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.nathamInvestigation),
        actions: [
          IconButton(
            tooltip: l10n.caseDocuments,
            onPressed: () => context.push('/cases/$caseId/documents'),
            icon: const Icon(Icons.folder_open_outlined),
          ),
        ],
      ),
      floatingActionButton: caseDetails.when(
        data: (caseItem) => ['owner', 'editor'].contains(caseItem.role)
            ? FloatingActionButton.extended(
                onPressed: () async {
                  final saved = await showDialog<bool>(
                    context: context,
                    builder: (_) => _NathamInvestigationDialog(caseId: caseId),
                  );
                  if (saved == true) {
                    ref.invalidate(nathamInvestigationsProvider(caseId));
                  }
                },
                icon: const Icon(Icons.add_rounded),
                label: Text(l10n.newNathamInvestigation),
              )
            : null,
        loading: () => null,
        error: (error, stack) => null,
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(nathamInvestigationsProvider(caseId));
          await ref.read(nathamInvestigationsProvider(caseId).future);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
          children: [
            Text(l10n.nathamIntro),
            const SizedBox(height: 18),
            investigations.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (error, stack) => Column(
                children: [
                  Text(l10n.caseLoadFailed),
                  TextButton(
                    onPressed: () =>
                        ref.invalidate(nathamInvestigationsProvider(caseId)),
                    child: Text(l10n.retry),
                  ),
                ],
              ),
              data: (items) {
                if (items.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      children: [
                        const Icon(Icons.fact_check_outlined, size: 40),
                        const SizedBox(height: 12),
                        Text(
                          l10n.noNathamInvestigations,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                }
                return Column(
                  children: [
                    for (final item in items)
                      Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          leading: const CircleAvatar(
                            child: Icon(Icons.fact_check_outlined),
                          ),
                          title: Text(item.title),
                          subtitle: Text(
                            '${_statusLabel(l10n, item.status)} · ${l10n.revision} ${item.revision}',
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () =>
                              context.push('/cases/$caseId/natham/${item.id}'),
                        ),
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

class _NathamInvestigationDialog extends ConsumerStatefulWidget {
  const _NathamInvestigationDialog({required this.caseId});

  final String caseId;

  @override
  ConsumerState<_NathamInvestigationDialog> createState() =>
      _NathamInvestigationDialogState();
}

class _NathamInvestigationDialogState
    extends ConsumerState<_NathamInvestigationDialog> {
  final _title = TextEditingController();
  final _district = TextEditingController();
  final _taluk = TextEditingController();
  final _village = TextEditingController();
  final _classification = TextEditingController();
  final _recordYear = TextEditingController();
  final _sourcePage = TextEditingController();
  final _sourceColumn = TextEditingController();
  final _surveyIdentifier = TextEditingController();

  String _localityType = 'village';
  String _documentType = 'natham_a_register';
  String _identifierSystem = 'natham_survey';
  String _issue = 'record_access';
  String _onlineResult = 'not_checked';
  String _aRegisterHolder = 'unknown';
  String _chittaHolder = 'unknown';
  bool _pattaPresent = false;
  bool _taxReceiptOnly = false;
  bool _publicUse = false;
  bool _governmentClassification = false;
  bool _conditionalOrder = false;
  bool _go221 = false;
  bool _go105 = false;
  bool _competingClaim = false;
  bool _courtCase = false;
  bool _stay = false;
  final Set<String> _selectedSourceFieldIds = {};
  bool _isPreviewing = false;
  bool _isSaving = false;
  String? _error;
  NathamTriageResult? _preview;

  @override
  void dispose() {
    _title.dispose();
    _district.dispose();
    _taluk.dispose();
    _village.dispose();
    _classification.dispose();
    _recordYear.dispose();
    _sourcePage.dispose();
    _sourceColumn.dispose();
    _surveyIdentifier.dispose();
    super.dispose();
  }

  Map<String, Object?> _buildInput() {
    final rawClassification = _classification.text.trim();
    final survey = _surveyIdentifier.text.trim();
    final identifierSource = switch (_documentType) {
      'natham_chitta' => 'natham_chitta',
      'natham_patta' => 'natham_patta',
      'deed' => 'deed',
      'fmb_or_sketch' => 'fmb',
      'town_survey_record' => 'tslr',
      'other' => 'other',
      _ => 'natham_a_register',
    };
    final records = <String>{};
    if (rawClassification.isNotEmpty) {
      records.add(switch (_documentType) {
        'settlement_register' => 'settlement_or_assignment_order',
        'deed' => 'registered_deed',
        _ => _documentType,
      });
    }
    if (_pattaPresent) records.add('natham_patta');
    if (_taxReceiptOnly) records.add('tax_receipt');
    if (_courtCase) records.add('court_order');

    final year = int.tryParse(_recordYear.text.trim());
    final page = int.tryParse(_sourcePage.text.trim());
    final classificationEntries = <Map<String, Object?>>[];
    if (rawClassification.isNotEmpty) {
      final entry = <String, Object?>{
        'rawText': rawClassification,
        'documentType': _documentType,
        'recordYear': year,
        'columnOrRemark': _sourceColumn.text.trim(),
        'sourcePage': page,
        'sourceState': 'unknown',
      }..removeWhere((key, value) => value == null || value == '');
      classificationEntries.add(entry);
    }

    final sourceFieldIds = _selectedSourceFieldIds.toList()..sort();
    return {
      'sourceFieldIds': sourceFieldIds,
      if (_district.text.trim().isNotEmpty) 'district': _district.text.trim(),
      if (_taluk.text.trim().isNotEmpty) 'taluk': _taluk.text.trim(),
      if (_village.text.trim().isNotEmpty) 'village': _village.text.trim(),
      'localityType': _localityType,
      'classificationEntries': classificationEntries,
      'identifiers': [
        if (survey.isNotEmpty)
          {
            'source': identifierSource,
            'system': _identifierSystem,
            'rawValue': survey,
          },
      ],
      'recordsAvailable': records.toList(),
      'issue': _issue,
      'onlineRecordResult': _onlineResult,
      'aRegisterHolder': _aRegisterHolder,
      'chittaHolder': _chittaHolder,
      'pattaPresent': _pattaPresent,
      'taxReceiptOnly': _taxReceiptOnly,
      'publicUseReference': _publicUse,
      'governmentClassificationClaim': _governmentClassification,
      'conditionalOrderPresent': _conditionalOrder,
      'officialCorrelationPresent': false,
      'go221Cited': _go221,
      'officialGoCopyPresent': false,
      'go105AmendmentCited': _go105,
      'officialGo105CopyPresent': false,
      'chennaiAreaApplicability': 'unknown',
      'competingClaim': _competingClaim,
      'courtCasePresent': _courtCase,
      'stayPresent': _stay,
    };
  }

  Future<void> _runPreview() async {
    FocusScope.of(context).unfocus();
    final input = _buildInput();
    setState(() {
      _isPreviewing = true;
      _error = null;
      _preview = null;
    });
    try {
      final result = await ref
          .read(nathamInvestigationRepositoryProvider)
          .preview(caseId: widget.caseId, input: input);
      if (mounted) setState(() => _preview = result);
    } catch (_) {
      if (mounted) {
        setState(() => _error = AppLocalizations.of(context).previewFailed);
      }
    } finally {
      if (mounted) {
        setState(() => _isPreviewing = false);
      }
    }
  }

  Future<void> _save() async {
    if (_preview == null) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await ref
          .read(nathamInvestigationRepositoryProvider)
          .createInvestigation(
            caseId: widget.caseId,
            input: _buildInput(),
            title: _title.text.trim().isEmpty ? null : _title.text.trim(),
          );
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(() => _error = AppLocalizations.of(context).saveFailed);
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _invalidatePreview() {
    if (_preview != null || _error != null) {
      setState(() {
        _preview = null;
        _error = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final reviewedSources = ref.watch(
      reviewedDocumentFieldsProvider(widget.caseId),
    );
    return AlertDialog(
      title: Text(l10n.newNathamInvestigation),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(
          child: AbsorbPointer(
            absorbing: _isPreviewing || _isSaving,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _field(
                  _title,
                  l10n.caseTitle,
                  onChanged: (_) => _invalidatePreview(),
                ),
                _field(
                  _district,
                  l10n.district,
                  onChanged: (_) => _invalidatePreview(),
                ),
                _field(
                  _taluk,
                  l10n.taluk,
                  onChanged: (_) => _invalidatePreview(),
                ),
                _field(
                  _village,
                  l10n.revenueVillage,
                  onChanged: (_) => _invalidatePreview(),
                ),
                _dropdown(
                  label: l10n.localityType,
                  value: _localityType,
                  items: {
                    'village': l10n.villageLocality,
                    'town': l10n.townLocality,
                    'municipality': l10n.municipalityLocality,
                    'corporation': l10n.corporationLocality,
                    'chennai_city': l10n.chennaiCityLocality,
                    'unknown': l10n.unknown,
                  },
                  onChanged: (value) => setState(() {
                    _localityType = value;
                    _preview = null;
                  }),
                ),
                const Divider(height: 28),
                Text(
                  l10n.sourceDocumentType,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                _dropdown(
                  label: l10n.sourceDocumentType,
                  value: _documentType,
                  items: {
                    'natham_a_register': l10n.nathamARegister,
                    'natham_chitta': l10n.nathamChitta,
                    'natham_adangal': l10n.nathamAdangal,
                    'natham_patta': l10n.nathamPatta,
                    'settlement_register': l10n.settlementRegister,
                    'fmb_or_sketch': l10n.fmbOrSketch,
                    'town_survey_record': l10n.townSurveyRecord,
                    'deed': l10n.registeredDeed,
                    'other': l10n.other,
                  },
                  onChanged: (value) => setState(() {
                    _documentType = value;
                    _preview = null;
                  }),
                ),
                _field(
                  _classification,
                  l10n.classificationTerm,
                  maxLines: 2,
                  onChanged: (_) => _invalidatePreview(),
                ),
                _field(
                  _recordYear,
                  l10n.recordYear,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => _invalidatePreview(),
                ),
                _field(
                  _sourcePage,
                  l10n.sourcePage,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => _invalidatePreview(),
                ),
                _field(
                  _sourceColumn,
                  l10n.sourceColumn,
                  onChanged: (_) => _invalidatePreview(),
                ),
                _field(
                  _surveyIdentifier,
                  l10n.surveyIdentifier,
                  onChanged: (_) => _invalidatePreview(),
                ),
                _dropdown(
                  label: l10n.identifierSystem,
                  value: _identifierSystem,
                  items: {
                    'natham_survey': l10n.nathamSurvey,
                    'old_survey': l10n.oldSurvey,
                    'new_survey': l10n.newSurvey,
                    'subdivision': l10n.subdivision,
                    'ward': l10n.ward,
                    'block': l10n.block,
                    'town_survey': l10n.townSurvey,
                    'patta_number': l10n.pattaNumber,
                    'document_number': l10n.documentNumber,
                    'other': l10n.other,
                  },
                  onChanged: (value) => setState(() {
                    _identifierSystem = value;
                    _preview = null;
                  }),
                ),
                const Divider(height: 28),
                Text(
                  l10n.linkReviewedDocumentFields,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.reviewedDocumentFieldsIntro,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                reviewedSources.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (error, stack) => Text(l10n.reviewedFieldsLoadFailed),
                  data: (allFields) {
                    final fields = allFields
                        .where((field) => field.isReviewed)
                        .toList();
                    if (fields.isEmpty) {
                      return Text(l10n.noReviewedDocumentFields);
                    }
                    return Column(
                      children: [
                        for (final source in fields)
                          CheckboxListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            value: _selectedSourceFieldIds.contains(
                              source.fieldExtractionId,
                            ),
                            title: Text(
                              '${source.fieldKey} · ${l10n.pageNumber} ${source.pageNumber}',
                            ),
                            subtitle: Text(
                              '${source.documentName}\n${source.rawText} → ${source.reviewedValueText} · ${source.reviewAction!.name}',
                            ),
                            onChanged: (selected) {
                              final fieldId = source.fieldExtractionId;
                              if (selected == true &&
                                  !_selectedSourceFieldIds.contains(fieldId) &&
                                  _selectedSourceFieldIds.length >= 50) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(l10n.maximumLinkedFields),
                                  ),
                                );
                                return;
                              }
                              setState(() {
                                if (selected == true) {
                                  _selectedSourceFieldIds.add(fieldId);
                                } else {
                                  _selectedSourceFieldIds.remove(fieldId);
                                }
                                _preview = null;
                                _error = null;
                              });
                            },
                          ),
                      ],
                    );
                  },
                ),
                _dropdown(
                  label: l10n.issue,
                  value: _issue,
                  items: {
                    'record_access': l10n.recordAccess,
                    'missing_holder': l10n.missingHolder,
                    'classification': l10n.classificationIssue,
                    'patta_transfer': l10n.pattaTransfer,
                    'survey_boundary': l10n.surveyBoundary,
                    'identifier_mismatch': l10n.identifierMismatch,
                    'public_use': l10n.publicUseIssue,
                    'competing_claim': l10n.competingClaimIssue,
                    'unknown': l10n.unknown,
                  },
                  onChanged: (value) => setState(() {
                    _issue = value;
                    _preview = null;
                  }),
                ),
                _dropdown(
                  label: l10n.onlineSearchResult,
                  value: _onlineResult,
                  items: {
                    'not_checked': l10n.notChecked,
                    'found': l10n.onlineFound,
                    'no_result': l10n.onlineNoResult,
                    'service_not_supported': l10n.serviceNotSupported,
                  },
                  onChanged: (value) => setState(() {
                    _onlineResult = value;
                    _preview = null;
                  }),
                ),
                _dropdown(
                  label: l10n.aRegisterHolder,
                  value: _aRegisterHolder,
                  items: {
                    'present': l10n.present,
                    'missing': l10n.missing,
                    'unknown': l10n.notKnown,
                  },
                  onChanged: (value) => setState(() {
                    _aRegisterHolder = value;
                    _preview = null;
                  }),
                ),
                _dropdown(
                  label: l10n.chittaHolder,
                  value: _chittaHolder,
                  items: {
                    'present': l10n.present,
                    'missing': l10n.missing,
                    'unknown': l10n.notKnown,
                  },
                  onChanged: (value) => setState(() {
                    _chittaHolder = value;
                    _preview = null;
                  }),
                ),
                const Divider(height: 28),
                _check(
                  l10n.pattaReported,
                  _pattaPresent,
                  (value) => _pattaPresent = value,
                ),
                _check(
                  l10n.taxReceiptOnly,
                  _taxReceiptOnly,
                  (value) => _taxReceiptOnly = value,
                ),
                _check(
                  l10n.possiblePublicUse,
                  _publicUse,
                  (value) => _publicUse = value,
                ),
                _check(
                  l10n.governmentClassification,
                  _governmentClassification,
                  (value) => _governmentClassification = value,
                ),
                _check(
                  l10n.conditionalOrder,
                  _conditionalOrder,
                  (value) => _conditionalOrder = value,
                ),
                _check(l10n.go221Reference, _go221, (value) => _go221 = value),
                _check(l10n.go105Reference, _go105, (value) => _go105 = value),
                _check(
                  l10n.competingClaim,
                  _competingClaim,
                  (value) => _competingClaim = value,
                ),
                _check(
                  l10n.courtCaseReported,
                  _courtCase,
                  (value) => _courtCase = value,
                ),
                _check(l10n.stayReported, _stay, (value) => _stay = value),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                if (_preview != null) ...[
                  const Divider(height: 28),
                  Text(
                    l10n.findings,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  if (_preview!.findings.isEmpty) Text(l10n.noFindings),
                  for (final finding in _preview!.findings)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.info_outline_rounded),
                      title: Text(finding['message'] as String? ?? ''),
                    ),
                  if (_preview!.sourceFields.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      l10n.linkedSourceFields,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    for (final source in _preview!.sourceFields)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.verified_outlined),
                        title: Text(
                          '${source['documentName'] ?? ''} · ${l10n.pageNumber} ${source['pageNumber'] ?? ''}',
                        ),
                        subtitle: Text(
                          '${source['fieldKey'] ?? ''}: ${source['reviewedValue'] ?? source['rawText'] ?? ''}',
                        ),
                      ),
                  ],
                  Text(
                    l10n.evidenceToRequest,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  if (_preview!.evidenceRequests.isEmpty)
                    Text(l10n.noEvidenceRequests),
                  for (final request in _preview!.evidenceRequests)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.description_outlined),
                      title: Text(request['code'] as String? ?? ''),
                      subtitle: Text(request['reason'] as String? ?? ''),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isPreviewing || _isSaving
              ? null
              : () => Navigator.of(context).pop(false),
          child: Text(l10n.cancel),
        ),
        OutlinedButton.icon(
          onPressed: _isPreviewing || _isSaving ? null : _runPreview,
          icon: _isPreviewing
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.preview_outlined),
          label: Text(l10n.preview),
        ),
        FilledButton(
          onPressed: _preview == null || _isPreviewing || _isSaving
              ? null
              : _save,
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(l10n.saveInvestigation),
        ),
      ],
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    int maxLines = 1,
    TextInputType? keyboardType,
    ValueChanged<String>? onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        decoration: InputDecoration(labelText: label),
        onChanged: onChanged,
      ),
    );
  }

  Widget _dropdown({
    required String label,
    required String value,
    required Map<String, String> items,
    required ValueChanged<String> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: DropdownButtonFormField<String>(
        initialValue: value,
        decoration: InputDecoration(labelText: label),
        items: [
          for (final entry in items.entries)
            DropdownMenuItem(value: entry.key, child: Text(entry.value)),
        ],
        onChanged: (next) {
          if (next != null) onChanged(next);
        },
      ),
    );
  }

  Widget _check(String label, bool value, ValueChanged<bool> update) {
    return CheckboxListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      value: value,
      title: Text(label),
      onChanged: (next) {
        setState(() {
          update(next ?? false);
          _preview = null;
        });
      },
    );
  }
}

class NathamInvestigationDetailPage extends ConsumerWidget {
  const NathamInvestigationDetailPage({
    required this.caseId,
    required this.investigationId,
    super.key,
  });

  final String caseId;
  final String investigationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final investigation = ref.watch(
      nathamInvestigationProvider((
        caseId: caseId,
        investigationId: investigationId,
      )),
    );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.nathamInvestigation)),
      body: investigation.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text(l10n.caseLoadFailed)),
        data: (item) => _InvestigationDetail(item: item),
      ),
    );
  }
}

class _InvestigationDetail extends StatelessWidget {
  const _InvestigationDetail({required this.item});

  final NathamInvestigation item;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hold =
        item.result.payload['holdPrivateTransactionOrOccupationAdvice'] == true;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(item.title, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(
          '${_statusLabel(l10n, item.status)} · ${l10n.revision} ${item.revision}',
        ),
        if (hold) ...[
          const SizedBox(height: 14),
          Card(
            color: Theme.of(context).colorScheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(l10n.professionalReviewRequired),
            ),
          ),
        ],
        const SizedBox(height: 20),
        _section(
          context,
          l10n.findings,
          item.result.findings
              .map((finding) => finding['message'] as String? ?? '')
              .toList(),
        ),
        _section(
          context,
          l10n.evidenceToRequest,
          item.result.evidenceRequests.map((request) {
            final records = request['records'];
            final names = records is List ? records.join(', ') : '';
            return '${request['reason'] ?? request['code'] ?? ''} ${names.isEmpty ? '' : '($names)'}';
          }).toList(),
        ),
        _section(context, l10n.nextSteps, item.result.nextSteps),
        const SizedBox(height: 16),
        Text(
          l10n.linkedSourceFields,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        if (item.sourceFields.isEmpty) Text(l10n.noLinkedSourceFields),
        for (final source in item.sourceFields)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: const Icon(Icons.verified_outlined),
              title: Text(source.fieldKey),
              subtitle: Text(
                '${source.documentName} · ${l10n.pageNumber} ${source.pageNumber}\n'
                '${source.rawText} → ${source.reviewedValue ?? source.rawText}\n'
                '${source.reviewAction} · ${source.engineName} ${source.engineVersion}',
              ),
            ),
          ),
        const SizedBox(height: 16),
        Text(
          l10n.revisionHistory,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        for (final revision in item.history)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.history_rounded),
            title: Text('${l10n.revision} ${revision.revision}'),
            subtitle: Text(revision.createdAt.toLocal().toString()),
          ),
        const SizedBox(height: 16),
        Text(l10n.noTitleVerdict, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }

  Widget _section(BuildContext context, String title, List<String> values) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (values.isEmpty) const Text('—'),
          for (final value in values)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.arrow_right_rounded),
              title: Text(value),
            ),
        ],
      ),
    );
  }
}

String _statusLabel(AppLocalizations l10n, String status) => switch (status) {
  'professional_review_required' => l10n.professionalReviewRequired,
  'intake_incomplete' => l10n.intakeIncomplete,
  'evidence_collection' => l10n.evidenceCollection,
  'ready_for_human_review' => l10n.readyForHumanReview,
  _ => status,
};
