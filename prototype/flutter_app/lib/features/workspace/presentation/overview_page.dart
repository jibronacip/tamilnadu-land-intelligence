import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import 'workspace_components.dart';

class OverviewPage extends StatelessWidget {
  const OverviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PageScroll(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageIntro(
            eyebrow: l10n.yourPropertyCase,
            title: l10n.goodMorning,
            subtitle: l10n.overviewSubtitle,
          ),
          const SizedBox(height: 22),
          const PropertyHero(),
          const SizedBox(height: 22),
          SectionHeading(
            title: l10n.evidenceAtGlance,
            subtitle: l10n.addedToCase,
          ),
          const SizedBox(height: 12),
          const EvidenceMetrics(),
          const SizedBox(height: 24),
          LayoutBuilder(builder: (context, constraints) {
            final split = constraints.maxWidth >= 820;
            if (split) {
              return const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 11, child: DocumentsPanel()),
                  SizedBox(width: 16),
                  Expanded(flex: 9, child: IssuesPanel()),
                ],
              );
            }
            return const Column(children: [
              DocumentsPanel(),
              SizedBox(height: 16),
              IssuesPanel(),
            ]);
          }),
          const SizedBox(height: 24),
          const ActionPreview(),
          const SizedBox(height: 20),
          const Disclaimer(),
        ],
      ),
    );
  }
}
