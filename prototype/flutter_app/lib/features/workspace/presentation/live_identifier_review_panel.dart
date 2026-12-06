import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_config.dart';
import '../../../core/network/api_client_provider.dart';
import '../../../features/auth/presentation/auth_providers.dart';
import '../../../features/cases/domain/land_case.dart';
import '../../../features/cases/presentation/case_api_providers.dart';
import '../../../features/parcels/domain/land_parcel.dart';
import '../../../features/parcels/domain/identifier_correlation.dart';
import '../../../features/parcels/presentation/identifier_correlation_providers.dart';
import '../../../features/parcels/presentation/parcel_api_providers.dart';
import '../../../theme/app_theme.dart';
import 'workspace_components.dart';

class LiveIdentifierReviewPanel extends ConsumerStatefulWidget {
  const LiveIdentifierReviewPanel({super.key});

  @override
  ConsumerState<LiveIdentifierReviewPanel> createState() =>
      _LiveIdentifierReviewPanelState();
}

class _LiveIdentifierReviewPanelState
    extends ConsumerState<LiveIdentifierReviewPanel> {
  String? _selectedCaseId;
  bool _busy = false;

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
            title: 'Identifier relationship review',
            trailing: 'LIVE API · ACCESS CONTROLLED',
          ),
          const SizedBox(height: 8),
          const Text(
            'Review proposed links between parcel identifiers across records. '
            'A reviewed relationship is an evidence note, not proof of ownership or title.',
            style: TextStyle(color: AppColors.muted, fontSize: 11, height: 1.5),
          ),
          const SizedBox(height: 14),
          if (!auth.isSignedIn)
            const _AccessNotice(
              icon: Icons.lock_outline_rounded,
              title: 'Sign in to access case evidence',
              detail:
                  'The live review panel stays disabled in demo mode. '
                  'Sample evidence shown elsewhere is not sent to the API.',
            )
          else if (!configured)
            const _AccessNotice(
              icon: Icons.settings_outlined,
              title: 'API connection is not configured',
              detail:
                  'Set a valid HTTPS API_BASE_URL and configure the '
                  'identity provider before loading live case records.',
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
      loading: () => const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => _InlineError(
        message: 'Could not load your cases. $error',
        onRetry: () => ref.invalidate(casesProvider),
      ),
      data: (cases) {
        if (cases.isEmpty) {
          return const _AccessNotice(
            icon: Icons.folder_open_outlined,
            title: 'No cases found',
            detail: 'Create a case before reviewing parcel identifiers.',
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
              onChanged: _busy
                  ? null
                  : (value) => setState(() => _selectedCaseId = value),
            ),
            const SizedBox(height: 12),
            Text(
              'Your role: ${selectedCase.role}',
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            _buildParcelEvidence(selectedCase, selectedCase.role),
          ],
        );
      },
    );
  }

  Widget _buildParcelEvidence(LandCase selectedCase, String role) {
    final parcelsAsync = ref.watch(parcelsProvider(selectedCase.id));
    final correlationsAsync = ref.watch(
      identifierCorrelationsProvider(selectedCase.id),
    );

    return parcelsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => _InlineError(
        message: 'Could not load parcel identifiers. $error',
        onRetry: () => ref.invalidate(parcelsProvider(selectedCase.id)),
      ),
      data: (parcels) {
        final identifiers = [
          for (final parcel in parcels) ...parcel.identifiers,
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _IdentifierInventory(
              identifiers: identifiers,
              onAddParcel: _busy || !{'owner', 'editor'}.contains(role)
                  ? null
                  : () => _createParcel(selectedCase.id),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Proposed relationships',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: _busy
                      ? null
                      : () => ref.invalidate(
                          identifierCorrelationsProvider(selectedCase.id),
                        ),
                  icon: const Icon(Icons.refresh_rounded, size: 19),
                ),
                OutlinedButton.icon(
                  onPressed: _busy || identifiers.length < 2
                      ? null
                      : () => _propose(selectedCase.id, identifiers),
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('Propose'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            correlationsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(12),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, _) => _InlineError(
                message: 'Could not load relationships. $error',
                onRetry: () => ref.invalidate(
                  identifierCorrelationsProvider(selectedCase.id),
                ),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return const _AccessNotice(
                    icon: Icons.account_tree_outlined,
                    title: 'No relationships proposed',
                    detail:
                        'Add at least two parcel identifiers, then '
                        'propose a relationship supported by a document or reference.',
                  );
                }
                return Column(
                  children: [
                    for (final item in items) ...[
                      _CorrelationCard(
                        item: item,
                        busy: _busy,
                        onReview: () => _review(selectedCase.id, item),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                );
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _createParcel(String caseId) async {
    final formKey = GlobalKey<FormState>();
    final district = TextEditingController();
    final taluk = TextEditingController();
    final village = TextEditingController();
    final town = TextEditingController();
    final ward = TextEditingController();
    final block = TextEditingController();
    final rawIdentifier = TextEditingController();
    final normalizedIdentifier = TextEditingController();
    var localityType = 'rural';
    var identifierSystem = 'survey_number';

    final result = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add parcel record'),
          content: SizedBox(
            width: 480,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: localityType,
                      decoration: const InputDecoration(
                        labelText: 'Locality type',
                      ),
                      items: const [
                        DropdownMenuItem(value: 'rural', child: Text('Rural')),
                        DropdownMenuItem(value: 'urban', child: Text('Urban')),
                        DropdownMenuItem(
                          value: 'unknown',
                          child: Text('Unknown'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => localityType = value);
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: district,
                      decoration: const InputDecoration(labelText: 'District'),
                    ),
                    TextFormField(
                      controller: taluk,
                      decoration: const InputDecoration(labelText: 'Taluk'),
                    ),
                    TextFormField(
                      controller: village,
                      decoration: const InputDecoration(
                        labelText: 'Revenue village',
                      ),
                    ),
                    TextFormField(
                      controller: town,
                      decoration: const InputDecoration(
                        labelText: 'Town (urban)',
                      ),
                    ),
                    TextFormField(
                      controller: ward,
                      decoration: const InputDecoration(
                        labelText: 'Ward (urban)',
                      ),
                    ),
                    TextFormField(
                      controller: block,
                      decoration: const InputDecoration(
                        labelText: 'Block (urban)',
                      ),
                    ),
                    const Divider(height: 24),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'First parcel identifier',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    DropdownButtonFormField<String>(
                      initialValue: identifierSystem,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Identifier type',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'survey_number',
                          child: Text('Survey number'),
                        ),
                        DropdownMenuItem(
                          value: 'subdivision',
                          child: Text('Subdivision'),
                        ),
                        DropdownMenuItem(
                          value: 'old_survey_number',
                          child: Text('Old survey number'),
                        ),
                        DropdownMenuItem(
                          value: 'tslr_number',
                          child: Text('TSLR number'),
                        ),
                        DropdownMenuItem(
                          value: 'ward_block_town_survey',
                          child: Text('Ward / Block / Town survey'),
                        ),
                        DropdownMenuItem(
                          value: 'patta_number',
                          child: Text('Patta number'),
                        ),
                        DropdownMenuItem(
                          value: 'registration_document_number',
                          child: Text('Registration document number'),
                        ),
                        DropdownMenuItem(value: 'other', child: Text('Other')),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => identifierSystem = value);
                        }
                      },
                    ),
                    TextFormField(
                      controller: rawIdentifier,
                      maxLength: 120,
                      decoration: const InputDecoration(
                        labelText: 'Identifier value',
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Enter the identifier as written in the source.'
                          : null,
                    ),
                    TextFormField(
                      controller: normalizedIdentifier,
                      maxLength: 120,
                      decoration: const InputDecoration(
                        labelText: 'Normalized value (optional)',
                      ),
                    ),
                    const Text(
                      'Enter the source value as written. Normalization is a separate convenience value and does not replace the original.',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                Navigator.pop(dialogContext, {
                  'localityType': localityType,
                  'district': district.text.trim(),
                  'taluk': taluk.text.trim(),
                  'revenueVillage': village.text.trim(),
                  'town': town.text.trim(),
                  'ward': ward.text.trim(),
                  'block': block.text.trim(),
                  'identifierSystem': identifierSystem,
                  'rawIdentifier': rawIdentifier.text.trim(),
                  'normalizedIdentifier': normalizedIdentifier.text.trim(),
                });
              },
              child: const Text('Save parcel'),
            ),
          ],
        ),
      ),
    );

    for (final controller in [
      district,
      taluk,
      village,
      town,
      ward,
      block,
      rawIdentifier,
      normalizedIdentifier,
    ]) {
      controller.dispose();
    }
    if (result == null || !mounted) return;

    setState(() => _busy = true);
    try {
      await ref
          .read(parcelRepositoryProvider)
          .createParcel(
            caseId: caseId,
            localityType: result['localityType']! as String,
            district: _nullableText(result['district']),
            taluk: _nullableText(result['taluk']),
            revenueVillage: _nullableText(result['revenueVillage']),
            town: _nullableText(result['town']),
            ward: _nullableText(result['ward']),
            block: _nullableText(result['block']),
            identifiers: [
              {
                'system': result['identifierSystem'],
                'rawValue': result['rawIdentifier'],
                if ((result['normalizedIdentifier']! as String).isNotEmpty)
                  'normalizedValue': result['normalizedIdentifier'],
              },
            ],
          );
      ref.invalidate(parcelsProvider(caseId));
      _showMessage('Parcel record saved.');
    } catch (error) {
      _showMessage('Parcel could not be saved: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _nullableText(Object? value) {
    final text = value as String?;
    return text == null || text.trim().isEmpty ? null : text.trim();
  }

  Future<void> _propose(
    String caseId,
    List<ParcelIdentifier> identifiers,
  ) async {
    final formKey = GlobalKey<FormState>();
    final summary = TextEditingController();
    final reference = TextEditingController();
    String? fromId;
    String? toId;
    var relation = 'same_as';

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Propose identifier relationship'),
          content: SizedBox(
            width: 460,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: fromId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'From identifier',
                      ),
                      items: [
                        for (final id in identifiers)
                          DropdownMenuItem(
                            value: id.id,
                            child: Text(
                              '${id.system}: ${id.rawValue}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (value) => setDialogState(() {
                        fromId = value;
                        toId = null;
                      }),
                      validator: (value) =>
                          value == null ? 'Select a source identifier.' : null,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: toId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'To identifier',
                      ),
                      items: [
                        for (final id in identifiers.where(
                          (item) => item.id != fromId,
                        ))
                          DropdownMenuItem(
                            value: id.id,
                            child: Text(
                              '${id.system}: ${id.rawValue}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (value) => setDialogState(() => toId = value),
                      validator: (value) {
                        if (value == null) {
                          return 'Select a target identifier.';
                        }
                        if (value == fromId) {
                          return 'Choose two different identifiers.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: relation,
                      decoration: const InputDecoration(labelText: 'Relation'),
                      items: const [
                        DropdownMenuItem(
                          value: 'same_as',
                          child: Text('Same as'),
                        ),
                        DropdownMenuItem(
                          value: 'split_into',
                          child: Text('Split into'),
                        ),
                        DropdownMenuItem(
                          value: 'merged_into',
                          child: Text('Merged into'),
                        ),
                        DropdownMenuItem(
                          value: 'renumbered_to',
                          child: Text('Renumbered to'),
                        ),
                        DropdownMenuItem(
                          value: 'partial',
                          child: Text('Partial relationship'),
                        ),
                        DropdownMenuItem(
                          value: 'uncertain',
                          child: Text('Uncertain'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => relation = value);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: summary,
                      minLines: 2,
                      maxLines: 4,
                      maxLength: 2000,
                      decoration: const InputDecoration(
                        labelText: 'Evidence summary',
                        hintText: 'Describe what the source document shows.',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Add an evidence summary.'
                          : null,
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: reference,
                      maxLength: 500,
                      decoration: const InputDecoration(
                        labelText: 'Evidence reference (optional)',
                        hintText: 'Document page, official reference, etc.',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Only propose a relationship you can support with evidence. '
                      'The API will enforce your case role.',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) {
                  return;
                }
                Navigator.pop(dialogContext, {
                  'fromIdentifierId': fromId!,
                  'toIdentifierId': toId!,
                  'relation': relation,
                  'evidenceSummary': summary.text.trim(),
                  if (reference.text.trim().isNotEmpty)
                    'evidenceReference': reference.text.trim(),
                });
              },
              child: const Text('Submit proposal'),
            ),
          ],
        ),
      ),
    );

    summary.dispose();
    reference.dispose();
    if (result == null || !mounted) {
      return;
    }

    setState(() => _busy = true);
    try {
      await ref
          .read(identifierCorrelationRepositoryProvider)
          .proposeCorrelation(
            caseId: caseId,
            fromIdentifierId: result['fromIdentifierId']!,
            toIdentifierId: result['toIdentifierId']!,
            relation: result['relation']!,
            evidenceSummary: result['evidenceSummary']!,
            evidenceReference: result['evidenceReference'],
          );
      ref.invalidate(identifierCorrelationsProvider(caseId));
      _showMessage('Relationship proposal submitted.');
    } catch (error) {
      _showMessage('Proposal failed: $error');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _review(String caseId, IdentifierCorrelation item) async {
    final reason = TextEditingController();
    var status = 'needs_more_evidence';
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Review relationship'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: status,
                  decoration: const InputDecoration(
                    labelText: 'Review outcome',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'accepted',
                      child: Text('Accept evidence relationship'),
                    ),
                    DropdownMenuItem(
                      value: 'rejected',
                      child: Text('Reject proposal'),
                    ),
                    DropdownMenuItem(
                      value: 'needs_more_evidence',
                      child: Text('Needs more evidence'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => status = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reason,
                  onChanged: (_) => setDialogState(() {}),
                  minLines: 2,
                  maxLines: 4,
                  maxLength: 2000,
                  decoration: const InputDecoration(
                    labelText: 'Review reason',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (status == 'accepted' &&
                    item.evidenceReference == null &&
                    item.sourceDocumentVersionId == null)
                  const Padding(
                    padding: EdgeInsets.only(top: 10),
                    child: Text(
                      'Acceptance is unavailable until an evidence reference '
                      'or source document is attached.',
                      style: TextStyle(color: AppColors.red, fontSize: 11),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed:
                  reason.text.trim().isEmpty ||
                      (status == 'accepted' &&
                          item.evidenceReference == null &&
                          item.sourceDocumentVersionId == null)
                  ? null
                  : () => Navigator.pop(dialogContext, {
                      'status': status,
                      'reason': reason.text.trim(),
                    }),
              child: const Text('Save review'),
            ),
          ],
        ),
      ),
    );
    reason.dispose();
    if (result == null || !mounted) return;

    setState(() => _busy = true);
    try {
      await ref
          .read(identifierCorrelationRepositoryProvider)
          .reviewCorrelation(
            caseId: caseId,
            correlationId: item.id,
            status: result['status']!,
            reason: result['reason']!,
          );
      ref.invalidate(identifierCorrelationsProvider(caseId));
      _showMessage('Review saved.');
    } catch (error) {
      _showMessage('Review failed: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _IdentifierInventory extends StatelessWidget {
  const _IdentifierInventory({required this.identifiers, this.onAddParcel});

  final List<ParcelIdentifier> identifiers;
  final VoidCallback? onAddParcel;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Parcel identifiers',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: onAddParcel,
                icon: const Icon(Icons.add_rounded, size: 15),
                label: const Text('Add parcel'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (identifiers.isEmpty)
            const Text(
              'No identifiers have been added to this case yet.',
              style: TextStyle(color: AppColors.muted, fontSize: 11),
            )
          else
            for (final identifier in identifiers)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${identifier.system} · ${identifier.rawValue}',
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (identifier.normalizedValue != null)
                      Text(
                        'Normalised: ${identifier.normalizedValue}',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 9,
                        ),
                      ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _CorrelationCard extends StatelessWidget {
  const _CorrelationCard({
    required this.item,
    required this.busy,
    required this.onReview,
  });

  final IdentifierCorrelation item;
  final bool busy;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    final status = item.status;
    final tone = status == 'accepted'
        ? StatusTone.success
        : status == 'rejected'
        ? StatusTone.danger
        : StatusTone.warning;
    final from =
        '${item.fromSystem ?? 'Identifier'}: '
        '${item.fromRawValue ?? item.fromIdentifierId}';
    final to =
        '${item.toSystem ?? 'Identifier'}: '
        '${item.toRawValue ?? item.toIdentifierId}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusPill(label: status.replaceAll('_', ' '), tone: tone),
              Text(
                item.relation.replaceAll('_', ' '),
                style: const TextStyle(
                  color: AppColors.forest,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            from,
            style: const TextStyle(fontSize: 11, color: AppColors.ink),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 4),
            child: Icon(Icons.south_rounded, size: 15, color: AppColors.muted),
          ),
          Text(to, style: const TextStyle(fontSize: 11, color: AppColors.ink)),
          const SizedBox(height: 9),
          Text(
            item.evidenceSummary,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 11,
              height: 1.45,
            ),
          ),
          if (item.evidenceReference != null) ...[
            const SizedBox(height: 7),
            Text(
              'Evidence reference: ${item.evidenceReference}',
              style: const TextStyle(
                color: AppColors.blue,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (item.reviewEvents.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text(
              'Review history',
              style: TextStyle(
                color: AppColors.ink,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
            for (final IdentifierCorrelationReviewEvent event
                in item.reviewEvents)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  '${event.newStatus.replaceAll('_', ' ')} · '
                  '${event.reason}',
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 10,
                    height: 1.4,
                  ),
                ),
              ),
          ],
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton(
              onPressed: busy ? null : onReview,
              child: const Text('Review'),
            ),
          ),
        ],
      ),
    );
  }
}

class _AccessNotice extends StatelessWidget {
  const _AccessNotice({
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
      IconButton(onPressed: onRetry, icon: const Icon(Icons.refresh_rounded)),
    ],
  );
}
