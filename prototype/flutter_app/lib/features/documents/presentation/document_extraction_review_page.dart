import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client_provider.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../cases/presentation/case_api_providers.dart';
import '../domain/document_extraction.dart';
import '../domain/document_page_sequence.dart';
import 'document_extraction_providers.dart';
import 'document_page_navigator.dart';
import 'reviewed_document_fields_provider.dart';
import '../../../theme/app_theme.dart';

List<(String, String)> _fieldClassificationOptions(AppLocalizations l10n) => [
  ('ocr_text', l10n.unclassifiedOcrText),
  ('owner_name', l10n.ownerNameField),
  ('survey_number', l10n.surveyNumberField),
  ('subdivision_number', l10n.subdivisionNumberField),
  ('extent', l10n.extentField),
  ('document_date', l10n.documentDateField),
  ('registration_number', l10n.registrationNumberField),
  ('village', l10n.villageField),
  ('taluk', l10n.talukField),
  ('district', l10n.districtField),
  ('patta_number', l10n.pattaNumberField),
  ('tslr_number', l10n.tslrNumberField),
];

class DocumentExtractionReviewPage extends ConsumerStatefulWidget {
  const DocumentExtractionReviewPage({
    required this.caseId,
    required this.documentVersionId,
    super.key,
  });

  final String caseId;
  final String documentVersionId;

  @override
  ConsumerState<DocumentExtractionReviewPage> createState() =>
      _DocumentExtractionReviewPageState();
}

class _DocumentExtractionReviewPageState
    extends ConsumerState<DocumentExtractionReviewPage> {
  final Set<String> _submittingFields = {};
  final Map<String, String> _selectedFieldsByPage = {};
  final Map<String, int> _selectedPagesByRun = {};

  void _selectPageField(String pageKey, String? fieldId) {
    setState(() {
      if (fieldId == null) {
        _selectedFieldsByPage.remove(pageKey);
      } else {
        _selectedFieldsByPage[pageKey] = fieldId;
      }
    });
  }

  Future<void> _reviewField(
    ExtractedDocumentField field,
    FieldReviewAction action,
  ) async {
    final l10n = AppLocalizations.of(context);
    String? submittedValue;
    String? reason;
    var fieldKey = 'ocr_text';

    if (action == FieldReviewAction.corrected) {
      final formKey = GlobalKey<FormState>();
      var correctedValue =
          field.normalizedValue?.toString() ??
          field.parsedValue?.toString() ??
          field.rawText;
      var correctionReason = '';
      final result =
          await showDialog<({String value, String reason, String fieldKey})>(
            context: context,
            builder: (dialogContext) => StatefulBuilder(
              builder: (context, setDialogState) => AlertDialog(
                title: Text(l10n.correctionDialogTitle),
                content: SizedBox(
                  width: 440,
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextFormField(
                          initialValue: correctedValue,
                          onChanged: (value) => correctedValue = value,
                          autofocus: true,
                          maxLength: 2000,
                          decoration: InputDecoration(
                            labelText: l10n.correctionValue,
                            hintText: l10n.correctionHint,
                            border: const OutlineInputBorder(),
                          ),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? l10n.correctionValueRequired
                              : null,
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: fieldKey,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: l10n.fieldClassification,
                          ),
                          items: _fieldClassificationOptions(l10n)
                              .map(
                                (entry) => DropdownMenuItem(
                                  value: entry.$1,
                                  child: Text(entry.$2),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setDialogState(() => fieldKey = value);
                            }
                          },
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          initialValue: '',
                          onChanged: (value) => correctionReason = value,
                          minLines: 2,
                          maxLines: 4,
                          maxLength: 1000,
                          decoration: InputDecoration(
                            labelText: l10n.reasonForCorrection,
                            border: const OutlineInputBorder(),
                          ),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? l10n.correctionReasonRequired
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: Text(l10n.cancel),
                  ),
                  FilledButton(
                    onPressed: () {
                      if (!formKey.currentState!.validate()) return;
                      Navigator.pop(dialogContext, (
                        value: correctedValue.trim(),
                        reason: correctionReason.trim(),
                        fieldKey: fieldKey,
                      ));
                    },
                    child: Text(l10n.saveCorrection),
                  ),
                ],
              ),
            ),
          );
      if (result == null) return;
      submittedValue = result.value;
      reason = result.reason;
      fieldKey = result.fieldKey;
    } else {
      final details = await _askReviewDetails(action);
      if (details == null) return;
      reason = details.reason;
      fieldKey = details.fieldKey;
    }
    if (!mounted) return;

    setState(() => _submittingFields.add(field.id));
    try {
      await ref
          .read(documentExtractionRepositoryProvider)
          .submitReview(
            caseId: widget.caseId,
            documentVersionId: widget.documentVersionId,
            extractionRunId: field.extractionRunId,
            fieldId: field.id,
            action: action,
            submittedValue: submittedValue,
            reason: reason,
            fieldKey: fieldKey,
          );
      ref.invalidate(
        documentExtractionsProvider((
          caseId: widget.caseId,
          documentVersionId: widget.documentVersionId,
        )),
      );
      ref.invalidate(reviewedDocumentFieldsProvider(widget.caseId));
      _showMessage(l10n.reviewSaved);
    } catch (_) {
      _showMessage(l10n.reviewFailed);
    } finally {
      if (mounted) setState(() => _submittingFields.remove(field.id));
    }
  }

  Future<({String? reason, String fieldKey})?> _askReviewDetails(
    FieldReviewAction action,
  ) async {
    final l10n = AppLocalizations.of(context);
    var reasonText = '';
    var fieldKey = 'ocr_text';
    final label = switch (action) {
      FieldReviewAction.confirmed => l10n.confirmationNoteOptional,
      FieldReviewAction.rejected => l10n.rejectionReasonOptional,
      FieldReviewAction.unreadable => l10n.unreadableNoteOptional,
      FieldReviewAction.corrected => l10n.reason,
    };
    final result = await showDialog<({String? reason, String fieldKey})>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(_actionLabel(l10n, action)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: fieldKey,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: l10n.fieldClassification,
                ),
                items: _fieldClassificationOptions(l10n)
                    .map(
                      (entry) => DropdownMenuItem(
                        value: entry.$1,
                        child: Text(entry.$2),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setDialogState(() => fieldKey = value);
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                initialValue: '',
                onChanged: (value) => reasonText = value,
                autofocus: true,
                minLines: 2,
                maxLines: 4,
                maxLength: 1000,
                decoration: InputDecoration(
                  labelText: label,
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, (
                reason: reasonText.trim().isEmpty ? null : reasonText.trim(),
                fieldKey: fieldKey,
              )),
              child: Text(l10n.submitReview),
            ),
          ],
        ),
      ),
    );
    return result;
  }

  String _actionLabel(AppLocalizations l10n, FieldReviewAction action) =>
      switch (action) {
        FieldReviewAction.confirmed => l10n.confirmField,
        FieldReviewAction.corrected => l10n.correctField,
        FieldReviewAction.rejected => l10n.rejectField,
        FieldReviewAction.unreadable => l10n.markUnreadable,
      };

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _buildRunSection(
    ExtractionRun run,
    List<DocumentPageInfo> allPages,
    List<ExtractedDocumentField> allFields,
    bool canReview,
  ) {
    final pageSequence = DocumentPageSequence(
      allPages.map((page) => page.pageNumber),
    );
    if (pageSequence.isEmpty) return const SizedBox.shrink();
    final pageNumbers = pageSequence.pageNumbers;
    final pageIndex = pageSequence.indexFor(_selectedPagesByRun[run.id]);
    final pageNumber = pageSequence.pageAt(pageIndex)!;
    final pageInfo = allPages.firstWhere(
      (page) => page.pageNumber == pageNumber,
    );
    final pageFields = allFields
        .where(
          (field) =>
              field.extractionRunId == run.id && field.pageNumber == pageNumber,
        )
        .toList();
    final pageKey = '${run.id}:$pageNumber';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _RunHeading(run: run),
        if (pageNumbers.length > 1) ...[
          const SizedBox(height: 10),
          _DocumentPageThumbnailStrip(
            caseId: widget.caseId,
            documentVersionId: widget.documentVersionId,
            pages: allPages,
            selectedPageNumber: pageNumber,
            onSelected: (selectedPage) {
              setState(() {
                _selectedPagesByRun[run.id] = selectedPage;
              });
            },
          ),
        ],
        if (pageNumbers.length > 1) ...[
          const SizedBox(height: 10),
          DocumentPageNavigator(
            pageNumbers: pageNumbers,
            currentIndex: pageIndex,
            pageLabel: AppLocalizations.of(context).documentPageLabel,
            previousPageLabel: AppLocalizations.of(
              context,
            ).previousDocumentPage,
            nextPageLabel: AppLocalizations.of(context).nextDocumentPage,
            onChanged: (index) {
              setState(() {
                _selectedPagesByRun[run.id] = pageNumbers[index];
              });
            },
          ),
        ],
        const SizedBox(height: 12),
        _PageSourcePreview(
          caseId: widget.caseId,
          documentVersionId: widget.documentVersionId,
          pageInfo: pageInfo,
          pageNumber: pageNumber,
          selectedFieldId: _selectedFieldsByPage[pageKey],
          onFieldSelected: (fieldId) => _selectPageField(pageKey, fieldId),
          fields: pageFields,
        ),
        if (pageFields.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              AppLocalizations.of(context).noTextRegionsOnPage,
              style: const TextStyle(color: AppColors.muted, fontSize: 11),
            ),
          ),
        for (final field in pageFields) ...[
          const SizedBox(height: 10),
          _ExtractedFieldCard(
            field: field,
            selected: field.id == _selectedFieldsByPage[pageKey],
            onSelect: () => _selectPageField(pageKey, field.id),
            canReview: canReview,
            busy: _submittingFields.contains(field.id),
            onReview: (action) => _reviewField(field, action),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final caseAsync = ref.watch(caseDetailProvider(widget.caseId));
    final extractionsAsync = ref.watch(
      documentExtractionsProvider((
        caseId: widget.caseId,
        documentVersionId: widget.documentVersionId,
      )),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.extractedFields)),
      body: caseAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => _Message(
          message: l10n.caseLoadFailed,
          onRetry: () => ref.invalidate(caseDetailProvider(widget.caseId)),
        ),
        data: (landCase) {
          final canReview = const {
            'owner',
            'editor',
            'reviewer',
          }.contains(landCase.role);
          return extractionsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => _Message(
              message: l10n.documentsLoadError,
              onRetry: () => ref.invalidate(
                documentExtractionsProvider((
                  caseId: widget.caseId,
                  documentVersionId: widget.documentVersionId,
                )),
              ),
            ),
            data: (bundle) {
              if (bundle.runs.isEmpty || bundle.pages.isEmpty) {
                return _Message(message: l10n.noExtractionsYet);
              }
              return RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(
                    documentExtractionsProvider((
                      caseId: widget.caseId,
                      documentVersionId: widget.documentVersionId,
                    )),
                  );
                  await ref.read(
                    documentExtractionsProvider((
                      caseId: widget.caseId,
                      documentVersionId: widget.documentVersionId,
                    )).future,
                  );
                },
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _DocumentSummary(
                      runCount: bundle.runs.length,
                      fieldCount: bundle.fields.length,
                      canReview: canReview,
                    ),
                    const SizedBox(height: 14),
                    for (final run in bundle.runs) ...[
                      _buildRunSection(
                        run,
                        bundle.pages,
                        bundle.fields,
                        canReview,
                      ),
                      const SizedBox(height: 18),
                    ],
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _DocumentSummary extends StatelessWidget {
  const _DocumentSummary({
    required this.runCount,
    required this.fieldCount,
    required this.canReview,
  });

  final int runCount;
  final int fieldCount;
  final bool canReview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.extractionSummary(fieldCount, runCount),
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            canReview ? l10n.reviewEachField : l10n.viewerReviewInstruction,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 11,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _RunHeading extends StatelessWidget {
  const _RunHeading({required this.run});

  final ExtractionRun run;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        const Icon(
          Icons.document_scanner_outlined,
          color: AppColors.forest,
          size: 18,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${run.engineName} ${run.engineVersion}',
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                l10n.extractionRunStatus(run.status, run.languages.join(', ')),
                style: const TextStyle(color: AppColors.muted, fontSize: 10),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DocumentPageThumbnailStrip extends ConsumerStatefulWidget {
  const _DocumentPageThumbnailStrip({
    required this.caseId,
    required this.documentVersionId,
    required this.pages,
    required this.selectedPageNumber,
    required this.onSelected,
  });

  final String caseId;
  final String documentVersionId;
  final List<DocumentPageInfo> pages;
  final int selectedPageNumber;
  final ValueChanged<int> onSelected;

  @override
  ConsumerState<_DocumentPageThumbnailStrip> createState() =>
      _DocumentPageThumbnailStripState();
}

class _DocumentPageThumbnailStripState
    extends ConsumerState<_DocumentPageThumbnailStrip> {
  late Future<String?> _tokenFuture;

  @override
  void initState() {
    super.initState();
    _tokenFuture = ref.read(supabaseAuthServiceProvider).readAccessToken();
  }

  @override
  void didUpdateWidget(covariant _DocumentPageThumbnailStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.caseId != widget.caseId ||
        oldWidget.documentVersionId != widget.documentVersionId) {
      _tokenFuture = ref.read(supabaseAuthServiceProvider).readAccessToken();
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authSessionProvider);
    final config = ref.watch(apiConfigProvider);
    if (!session.isSignedIn || !config.isConfigured) {
      return const SizedBox.shrink();
    }

    return FutureBuilder<String?>(
      future: _tokenFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox(
            height: 94,
            child: Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }
        final token = snapshot.data;
        if (snapshot.hasError || token == null || token.isEmpty) {
          return SizedBox(
            height: 94,
            child: Center(
              child: Text(
                AppLocalizations.of(context).sourcePagePreviewUnavailable,
                style: const TextStyle(color: AppColors.muted, fontSize: 10),
              ),
            ),
          );
        }
        return SizedBox(
          height: 94,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: widget.pages.length,
            itemBuilder: (context, index) {
              final page = widget.pages[index];
              final selected = page.pageNumber == widget.selectedPageNumber;
              final uri = config.baseUri.replace(
                path:
                    '${config.baseUri.path}/api/v1/cases/'
                    '${Uri.encodeComponent(widget.caseId)}/documents/'
                    '${Uri.encodeComponent(widget.documentVersionId)}/pages/'
                    '${page.pageNumber}/thumbnail',
              );
              return Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: Semantics(
                  key: ValueKey('document-page-${page.pageNumber}'),
                  button: true,
                  selected: selected,
                  label:
                      '${AppLocalizations.of(context).documentPageLabel} ${page.pageNumber}',
                  child: InkWell(
                    onTap: () => widget.onSelected(page.pageNumber),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: 64,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: selected ? AppColors.blue : AppColors.line,
                          width: selected ? 2 : 1,
                        ),
                        color: AppColors.canvas,
                      ),
                      child: Column(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: page.hasThumbnail
                                  ? Image.network(
                                      uri.toString(),
                                      headers: {
                                        'Authorization': 'Bearer $token',
                                      },
                                      width: 58,
                                      cacheWidth: 160,
                                      fit: BoxFit.cover,
                                      loadingBuilder:
                                          (
                                            context,
                                            child,
                                            progress,
                                          ) => progress == null
                                          ? child
                                          : const Center(
                                              child: SizedBox(
                                                width: 14,
                                                height: 14,
                                                child:
                                                    CircularProgressIndicator(
                                                      strokeWidth: 1.5,
                                                    ),
                                              ),
                                            ),
                                      errorBuilder: (context, error, stack) =>
                                          const Center(
                                            child: Icon(
                                              Icons.broken_image_outlined,
                                              color: AppColors.muted,
                                              size: 18,
                                            ),
                                          ),
                                    )
                                  : const Center(
                                      child: Icon(
                                        Icons.description_outlined,
                                        color: AppColors.muted,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${page.pageNumber}',
                            style: TextStyle(
                              color: selected ? AppColors.blue : AppColors.ink,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _PageSourcePreview extends ConsumerStatefulWidget {
  const _PageSourcePreview({
    required this.caseId,
    required this.documentVersionId,
    required this.pageInfo,
    required this.pageNumber,
    required this.fields,
    required this.selectedFieldId,
    required this.onFieldSelected,
  });

  final String caseId;
  final String documentVersionId;
  final DocumentPageInfo pageInfo;
  final int pageNumber;
  final List<ExtractedDocumentField> fields;
  final String? selectedFieldId;
  final ValueChanged<String?> onFieldSelected;

  @override
  ConsumerState<_PageSourcePreview> createState() => _PageSourcePreviewState();
}

class _PageSourcePreviewState extends ConsumerState<_PageSourcePreview> {
  late Future<String?> _tokenFuture;

  @override
  void initState() {
    super.initState();
    _tokenFuture = ref.read(supabaseAuthServiceProvider).readAccessToken();
  }

  @override
  void didUpdateWidget(covariant _PageSourcePreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.caseId != widget.caseId ||
        oldWidget.documentVersionId != widget.documentVersionId) {
      _tokenFuture = ref.read(supabaseAuthServiceProvider).readAccessToken();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = ref.watch(authSessionProvider);
    final config = ref.watch(apiConfigProvider);
    if (!session.isSignedIn || !config.isConfigured) {
      return const SizedBox.shrink();
    }
    if (widget.pageInfo.processingStatus != 'rendered') {
      return _PreviewUnavailable(message: l10n.sourcePagePreviewUnavailable);
    }

    return FutureBuilder<String?>(
      future: _tokenFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 8),
                  Text(
                    l10n.sourcePagePreviewLoading,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        final token = snapshot.data;
        if (token == null || token.isEmpty) {
          return _PreviewUnavailable(
            message: l10n.sourcePagePreviewUnavailable,
          );
        }

        final baseUri = config.baseUri;
        final relativePath =
            'api/v1/cases/${Uri.encodeComponent(widget.caseId)}'
            '/documents/${Uri.encodeComponent(widget.documentVersionId)}'
            '/pages/${widget.pageNumber}/preview';
        final uri = baseUri.replace(path: '${baseUri.path}/$relativePath');
        ExtractedDocumentField? selectedField;
        for (final field in widget.fields) {
          if (field.id == widget.selectedFieldId) selectedField = field;
        }
        final aspectRatio =
            widget.pageInfo.sourceWidth / widget.pageInfo.sourceHeight;

        return Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.canvas,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.sourcePagePreview,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: AspectRatio(
                  aspectRatio: aspectRatio.clamp(0.25, 4.0).toDouble(),
                  child: LayoutBuilder(
                    builder: (context, constraints) => Semantics(
                      container: true,
                      label:
                          '${l10n.sourcePagePreview}, ${l10n.documentPageLabel} ${widget.pageNumber}',
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapDown: (details) {
                          final x =
                              details.localPosition.dx / constraints.maxWidth;
                          final y =
                              details.localPosition.dy / constraints.maxHeight;
                          ExtractedDocumentField? hit;
                          for (final field in widget.fields.reversed) {
                            final left = field.bboxLeft;
                            final top = field.bboxTop;
                            final width = field.bboxWidth;
                            final height = field.bboxHeight;
                            if ([
                              left,
                              top,
                              width,
                              height,
                            ].any((value) => value == null)) {
                              continue;
                            }
                            if (x >= left! &&
                                y >= top! &&
                                x <= left + width! &&
                                y <= top + height!) {
                              hit = field;
                              break;
                            }
                          }
                          widget.onFieldSelected(hit?.id);
                        },
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.network(
                              uri.toString(),
                              headers: {'Authorization': 'Bearer $token'},
                              cacheWidth:
                                  (constraints.maxWidth *
                                          MediaQuery.devicePixelRatioOf(
                                            context,
                                          ))
                                      .round()
                                      .clamp(320, 1800),
                              fit: BoxFit.fill,
                              filterQuality: FilterQuality.medium,
                              loadingBuilder: (context, child, progress) =>
                                  progress == null
                                  ? child
                                  : Center(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const CircularProgressIndicator(),
                                          const SizedBox(height: 8),
                                          Text(
                                            l10n.sourcePagePreviewLoading,
                                            style: const TextStyle(
                                              color: AppColors.muted,
                                              fontSize: 10,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                              errorBuilder: (context, error, stack) =>
                                  _PreviewUnavailable(
                                    message: l10n.sourcePagePreviewUnavailable,
                                  ),
                            ),
                            CustomPaint(
                              painter: _PageBoundsPainter(
                                fields: widget.fields,
                                selectedFieldId: widget.selectedFieldId,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 7),
              Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.blue, width: 2),
                      color: AppColors.blue.withValues(alpha: 0.12),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    l10n.sourcePageRegionLegend,
                    style: const TextStyle(color: AppColors.muted, fontSize: 9),
                  ),
                ],
              ),
              if (selectedField != null) ...[
                const SizedBox(height: 8),
                Text(
                  '${l10n.sourcePageSelectedField}: ${selectedField.fieldKey} · ${selectedField.rawText}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _PreviewUnavailable extends StatelessWidget {
  const _PreviewUnavailable({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    color: AppColors.canvas,
    child: Text(
      message,
      textAlign: TextAlign.center,
      style: const TextStyle(color: AppColors.muted, fontSize: 10, height: 1.4),
    ),
  );
}

class _PageBoundsPainter extends CustomPainter {
  const _PageBoundsPainter({
    required this.fields,
    required this.selectedFieldId,
  });

  final List<ExtractedDocumentField> fields;
  final String? selectedFieldId;

  @override
  void paint(Canvas canvas, Size size) {
    for (final field in fields.take(300)) {
      final left = field.bboxLeft;
      final top = field.bboxTop;
      final width = field.bboxWidth;
      final height = field.bboxHeight;
      if ([left, top, width, height].any((value) => value == null)) continue;
      final x = left!.clamp(0.0, 1.0).toDouble();
      final y = top!.clamp(0.0, 1.0).toDouble();
      final right = (x + width!).clamp(x, 1.0).toDouble();
      final bottom = (y + height!).clamp(y, 1.0).toDouble();
      if (right <= x || bottom <= y) continue;

      final review = field.reviewEvents.isEmpty
          ? null
          : field.reviewEvents.last.action;
      final color = switch (review) {
        FieldReviewAction.confirmed ||
        FieldReviewAction.corrected => AppColors.forest,
        FieldReviewAction.rejected => AppColors.red,
        _ => AppColors.blue,
      };
      final selected = field.id == selectedFieldId;
      final rect = Rect.fromLTRB(
        x * size.width,
        y * size.height,
        right * size.width,
        bottom * size.height,
      );
      canvas.drawRect(
        rect,
        Paint()
          ..color = color.withValues(alpha: selected ? 0.28 : 0.12)
          ..style = PaintingStyle.fill,
      );
      canvas.drawRect(
        rect,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = selected ? 3 : 1.5,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PageBoundsPainter oldDelegate) =>
      oldDelegate.fields != fields ||
      oldDelegate.selectedFieldId != selectedFieldId;
}

class _ExtractedFieldCard extends StatelessWidget {
  const _ExtractedFieldCard({
    required this.field,
    required this.selected,
    required this.onSelect,
    required this.canReview,
    required this.busy,
    required this.onReview,
  });

  final ExtractedDocumentField field;
  final bool selected;
  final VoidCallback onSelect;
  final bool canReview;
  final bool busy;
  final ValueChanged<FieldReviewAction> onReview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final latestReview = field.reviewEvents.isEmpty
        ? null
        : field.reviewEvents.last;
    final currentValue = latestReview?.action == FieldReviewAction.corrected
        ? latestReview!.submittedValue
        : field.normalizedValue ?? field.parsedValue;
    final bounds = [
      field.bboxLeft,
      field.bboxTop,
      field.bboxWidth,
      field.bboxHeight,
    ];
    final hasBounds = bounds.every((value) => value != null);
    final label = field.fieldKey.replaceAll('_', ' ');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: selected ? AppColors.blue.withValues(alpha: 0.06) : null,
        border: Border.all(
          color: selected ? AppColors.blue : AppColors.line,
          width: selected ? 1.8 : 1,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton.icon(
                onPressed: onSelect,
                icon: const Icon(Icons.center_focus_strong, size: 15),
                label: Text(l10n.highlightOnSourcePage),
              ),
              Text(
                label.toUpperCase(),
                style: const TextStyle(
                  color: AppColors.forest,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
              _ReviewStatus(event: latestReview),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            l10n.extractedText,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          SelectableText(
            field.rawText,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (currentValue != null &&
              currentValue.toString() != field.rawText) ...[
            const SizedBox(height: 8),
            Text(
              l10n.reviewedValue,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 3),
            SelectableText(
              currentValue.toString(),
              style: const TextStyle(
                color: AppColors.forest,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _MetadataItem(
                label: l10n.sourcePageLabel,
                value: '${field.pageNumber}',
              ),
              _MetadataItem(
                label: l10n.pageSize,
                value:
                    '${field.sourceWidth.toStringAsFixed(1)} × ${field.sourceHeight.toStringAsFixed(1)} ${field.dimensionUnit}',
              ),
              if (field.confidence != null)
                _MetadataItem(
                  label: l10n.confidence,
                  value: '${(field.confidence! * 100).toStringAsFixed(1)}%',
                ),
              if (field.languageCode != null)
                _MetadataItem(
                  label: l10n.languageLabel,
                  value: field.languageCode!,
                ),
            ],
          ),
          if (hasBounds) ...[
            const SizedBox(height: 6),
            Text(
              l10n.sourceRegion(
                (field.bboxLeft! * 100).toStringAsFixed(1),
                (field.bboxTop! * 100).toStringAsFixed(1),
                (field.bboxWidth! * 100).toStringAsFixed(1),
                (field.bboxHeight! * 100).toStringAsFixed(1),
              ),
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 9,
                height: 1.4,
              ),
            ),
          ],
          if (field.reviewEvents.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 8),
            Text(
              l10n.reviewHistory,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
            for (final event in field.reviewEvents)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  '${_reviewActionLabel(l10n, event.action)} · ${event.createdAt.toLocal()}'
                  '${event.submittedValue == null ? '' : ' · ${l10n.valueLabel}: ${event.submittedValue}'}'
                  '${event.reason == null ? '' : ' · ${event.reason}'}',
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 10,
                    height: 1.4,
                  ),
                ),
              ),
          ],
          if (canReview) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                OutlinedButton.icon(
                  onPressed: busy
                      ? null
                      : () => onReview(FieldReviewAction.confirmed),
                  icon: const Icon(Icons.check_rounded, size: 15),
                  label: Text(l10n.confirmField),
                ),
                OutlinedButton.icon(
                  onPressed: busy
                      ? null
                      : () => onReview(FieldReviewAction.corrected),
                  icon: const Icon(Icons.edit_outlined, size: 15),
                  label: Text(l10n.correctField),
                ),
                OutlinedButton(
                  onPressed: busy
                      ? null
                      : () => onReview(FieldReviewAction.rejected),
                  child: Text(l10n.rejectField),
                ),
                OutlinedButton(
                  onPressed: busy
                      ? null
                      : () => onReview(FieldReviewAction.unreadable),
                  child: Text(l10n.markUnreadable),
                ),
                if (busy)
                  const Padding(
                    padding: EdgeInsets.all(8),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

String _reviewActionLabel(AppLocalizations l10n, FieldReviewAction action) =>
    switch (action) {
      FieldReviewAction.confirmed => l10n.fieldConfirmed,
      FieldReviewAction.corrected => l10n.fieldCorrected,
      FieldReviewAction.rejected => l10n.fieldRejected,
      FieldReviewAction.unreadable => l10n.fieldUnreadable,
    };

class _ReviewStatus extends StatelessWidget {
  const _ReviewStatus({required this.event});

  final FieldReviewEvent? event;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final label = event == null
        ? l10n.unreviewed
        : _reviewActionLabel(l10n, event!.action);
    final color = switch (event?.action) {
      FieldReviewAction.confirmed => AppColors.forest,
      FieldReviewAction.corrected => AppColors.blue,
      FieldReviewAction.rejected => AppColors.red,
      FieldReviewAction.unreadable || null => AppColors.muted,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _MetadataItem extends StatelessWidget {
  const _MetadataItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        '$label: ',
        style: const TextStyle(color: AppColors.muted, fontSize: 9),
      ),
      Text(
        value,
        style: const TextStyle(
          color: AppColors.ink,
          fontSize: 9,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  );
}

class _Message extends StatelessWidget {
  const _Message({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 12,
                height: 1.5,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              OutlinedButton(onPressed: onRetry, child: Text(l10n.retry)),
            ],
          ],
        ),
      ),
    );
  }
}
