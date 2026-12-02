import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../../theme/app_theme.dart';
import '../../../data/demo_data.dart';
import 'workspace_components.dart';

class ActionPlanPage extends StatelessWidget {
  const ActionPlanPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PageScroll(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageIntro(
            eyebrow: l10n.guidedNextSteps,
            title: l10n.actionPlan,
            subtitle: l10n.actionPlanSubtitle,
          ),
          const SizedBox(height: 22),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PanelHeader(
                  title: l10n.recommendedSequence,
                  trailing: l10n.threeActions,
                ),
                const SizedBox(height: 18),
                for (var i = 0; i < DemoData.actions.length; i++) ...[
                  ActionDetail(
                    index: i + 1,
                    title: _actionTitle(l10n, i),
                    detail: _actionDetail(l10n, i),
                    owner: DemoData.actions[i].owner == 'You'
                        ? l10n.you
                        : l10n.professionalReview,
                  ),
                  if (i != DemoData.actions.length - 1)
                    const Padding(
                      padding: EdgeInsets.only(left: 15, top: 12, bottom: 12),
                      child: Divider(height: 1),
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Disclaimer(),
        ],
      ),
    );
  }

  String _actionTitle(AppLocalizations l10n, int index) => switch (index) {
        0 => l10n.confirmFmbExtent,
        1 => l10n.addEcPeriod,
        _ => l10n.askSurveyor,
      };

  String _actionDetail(AppLocalizations l10n, int index) => switch (index) {
        0 => l10n.reviewHighlightedField,
        1 => l10n.chooseSroPeriod,
        _ => l10n.qualifiedReview,
      };
}
