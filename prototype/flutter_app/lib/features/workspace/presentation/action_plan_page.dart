import 'package:flutter/material.dart';

import '../../../data/demo_data.dart';
import 'workspace_components.dart';

class ActionPlanPage extends StatelessWidget {
  const ActionPlanPage({super.key});

  @override
  Widget build(BuildContext context) => PageScroll(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const PageIntro(
            eyebrow: 'GUIDED NEXT STEPS',
            title: 'Action plan',
            subtitle: 'A practical list of what to check next and why.',
          ),
          const SizedBox(height: 22),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PanelHeader(
                  title: 'Recommended sequence',
                  trailing: '03 ACTIONS',
                ),
                const SizedBox(height: 18),
                for (var i = 0; i < DemoData.actions.length; i++) ...[
                  ActionDetail(
                    index: i + 1,
                    title: DemoData.actions[i].title,
                    detail: DemoData.actions[i].detail,
                    owner: DemoData.actions[i].owner,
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
        ]),
      );
}
