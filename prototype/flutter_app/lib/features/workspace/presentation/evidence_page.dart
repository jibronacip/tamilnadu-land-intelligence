import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../../theme/app_theme.dart';
import 'workspace_components.dart';
import 'live_identifier_review_panel.dart';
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
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PanelHeader(
                  title: l10n.extentComparison,
                  trailing: l10n.needsReview,
                ),
                const SizedBox(height: 17),
                ComparisonLine(
                  source: l10n.registeredDeed,
                  value: '1,200 sq. ft.',
                  status: l10n.extracted,
                  tone: StatusTone.success,
                ),
                const Divider(height: 22),
                ComparisonLine(
                  source: l10n.fmbSketch,
                  value: l10n.extentNeedsConfirmation,
                  status: l10n.needsReview,
                  tone: StatusTone.warning,
                ),
                const Divider(height: 22),
                ComparisonLine(
                  source: l10n.pattaChitta,
                  value: l10n.notCompared,
                  status: l10n.pending,
                  tone: StatusTone.neutral,
                ),
                const SizedBox(height: 15),
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: AppColors.amberSoft,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Text(
                    l10n.comparisonCaution,
                    style: const TextStyle(
                      fontSize: 11,
                      height: 1.5,
                      color: Color(0xFF79531B),
                    ),
                  ),
                ),
              ],
            ),
          ),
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
