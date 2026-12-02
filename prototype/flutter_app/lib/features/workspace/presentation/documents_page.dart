import 'package:flutter/material.dart';

import '../../../data/demo_data.dart';
import '../../../theme/app_theme.dart';
import 'workspace_components.dart';

class DocumentsPage extends StatelessWidget {
  const DocumentsPage({super.key});

  @override
  Widget build(BuildContext context) => PageScroll(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const PageIntro(
              eyebrow: 'CASE FILES',
              title: 'Documents',
              subtitle:
                  'Keep every record organised and review extracted details.'),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
                color: AppColors.forestDark,
                borderRadius: BorderRadius.circular(22)),
            child: Row(children: [
              const Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text('Build your evidence file',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800)),
                    SizedBox(height: 6),
                    Text(
                        'Add a clear scan or PDF. You can continue with partial records.',
                        style: TextStyle(
                            color: Color(0xFFB9D2C8), fontSize: 12)),
                  ])),
              IconButton.filled(
                  onPressed: () =>
                      showWorkspaceNotice(context, 'Upload flow is planned next.'),
                  style: IconButton.styleFrom(
                      backgroundColor: AppColors.lime,
                      foregroundColor: AppColors.forestDark),
                  icon: const Icon(Icons.add_rounded)),
            ]),
          ),
          const SizedBox(height: 20),
          const SectionHeading(
              title: 'Uploaded records',
              subtitle: 'Synthetic sample documents for this prototype'),
          const SizedBox(height: 12),
          Panel(
              child: Column(children: [
            for (var i = 0; i < DemoData.documents.length; i++) ...[
              DocumentRow(document: DemoData.documents[i]),
              if (i != DemoData.documents.length - 1)
                const Divider(height: 1),
            ],
          ])),
          const SizedBox(height: 18),
          const Disclaimer(),
        ]),
      );
}

