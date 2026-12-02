import 'package:flutter/material.dart';

import 'workspace_components.dart';

class OverviewPage extends StatelessWidget {
  const OverviewPage({super.key});

  @override
  Widget build(BuildContext context) => PageScroll(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PageIntro(
                eyebrow: 'YOUR PROPERTY CASE',
                title: 'Good morning.',
                subtitle:
                    'Here is the latest view of your property records.'),
            const SizedBox(height: 22),
            const PropertyHero(),
            const SizedBox(height: 22),
            const SectionHeading(
                title: 'Evidence at a glance',
                subtitle: 'What has been added to this case'),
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
                    ]);
              }
              return const Column(children: [
                DocumentsPanel(),
                SizedBox(height: 16),
                IssuesPanel()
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

