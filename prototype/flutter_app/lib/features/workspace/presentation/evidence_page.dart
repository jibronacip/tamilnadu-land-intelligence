import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import 'workspace_components.dart';

class EvidencePage extends StatelessWidget {
  const EvidencePage({super.key});

  @override
  Widget build(BuildContext context) => PageScroll(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const PageIntro(
              eyebrow: 'RECORD COMPARISON',
              title: 'Evidence review',
              subtitle:
                  'Compare what each source records. Keep differences visible.'),
          const SizedBox(height: 22),
          const EvidenceMetrics(),
          const SizedBox(height: 20),
          Panel(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                const PanelHeader(
                    title: 'Extent comparison', trailing: 'NEEDS REVIEW'),
                const SizedBox(height: 17),
                const ComparisonLine(
                    source: 'Registered deed',
                    value: '1,200 sq. ft.',
                    status: 'Extracted',
                    tone: StatusTone.success),
                const Divider(height: 22),
                const ComparisonLine(
                    source: 'FMB sketch',
                    value: 'Extent field needs confirmation',
                    status: 'Review',
                    tone: StatusTone.warning),
                const Divider(height: 22),
                const ComparisonLine(
                    source: 'Patta / Chitta',
                    value: 'Not compared in this sample',
                    status: 'Pending',
                    tone: StatusTone.neutral),
                const SizedBox(height: 15),
                Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                        color: AppColors.amberSoft,
                        borderRadius: BorderRadius.circular(13)),
                    child: const Text(
                        'The platform has not established whether these values refer to the same parcel or whether a subdivision or later event explains the difference.',
                        style: TextStyle(
                            fontSize: 11,
                            height: 1.5,
                            color: Color(0xFF79531B)))),
              ])),
          const SizedBox(height: 16),
          const IssuesPanel(),
          const SizedBox(height: 18),
          const Disclaimer(),
        ]),
      );
}

