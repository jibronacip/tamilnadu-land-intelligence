import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../theme/app_theme.dart';
import '../../documents/presentation/document_providers.dart';
import 'workspace_components.dart';

class DocumentsPage extends ConsumerWidget {
  const DocumentsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final documentsAsync = ref.watch(documentsProvider);

    return PageScroll(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageIntro(
            eyebrow: 'CASE FILES',
            title: 'Documents',
            subtitle:
                'Keep every record organised and review extracted details.',
          ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.forestDark,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Build your evidence file',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Add a clear scan or PDF. You can continue with partial records.',
                        style: TextStyle(
                          color: Color(0xFFB9D2C8),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton.filled(
                  onPressed: () => showWorkspaceNotice(
                    context,
                    'Upload flow is planned next.',
                  ),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.lime,
                    foregroundColor: AppColors.forestDark,
                  ),
                  icon: const Icon(Icons.add_rounded),
                  tooltip: 'Add a document',
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeading(
            title: 'Uploaded records',
            subtitle: 'Synthetic sample documents for this prototype',
          ),
          const SizedBox(height: 12),
          Panel(
            child: documentsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (error, stackTrace) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Documents could not be loaded.',
                    style: TextStyle(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Check your connection and try again.',
                    style: TextStyle(color: AppColors.muted),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => ref.invalidate(documentsProvider),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Retry'),
                  ),
                ],
              ),
              data: (documents) {
                if (documents.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      'No documents have been added to this case yet.',
                      style: TextStyle(color: AppColors.muted),
                    ),
                  );
                }

                return Column(
                  children: [
                    for (var i = 0; i < documents.length; i++) ...[
                      DocumentRow(document: documents[i]),
                      if (i != documents.length - 1)
                        const Divider(height: 1),
                    ],
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 18),
          const Disclaimer(),
        ],
      ),
    );
  }
}
