import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import 'workspace_components.dart';
import 'live_identifier_review_panel.dart';
import 'live_document_comparison_panel.dart';
import '../../spatial_validation/presentation/spatial_validation_review_panel.dart';

class EvidencePage extends StatelessWidget {
  const EvidencePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PageScroll(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageIntro(
            eyebrow: l10n.recordComparison,
            title: l10n.evidenceReview,
            subtitle: l10n.evidenceReviewSubtitle,
          ),
          const SizedBox(height: 22),
          const EvidenceMetrics(),
          const SizedBox(height: 20),
          const LiveDocumentComparisonPanel(),
          const SizedBox(height: 16),
          const LiveIdentifierReviewPanel(),
          const SizedBox(height: 16),
          const SpatialValidationReviewPanel(),
          const SizedBox(height: 16),
          const IssuesPanel(),
          const SizedBox(height: 18),
          const Disclaimer(),
        ],
      ),
    );
  }
}
