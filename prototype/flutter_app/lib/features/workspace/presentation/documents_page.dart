import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../../theme/app_theme.dart';
import '../../documents/presentation/document_providers.dart';
import 'workspace_components.dart';

class DocumentsPage extends ConsumerWidget {
  const DocumentsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final documentsAsync = ref.watch(documentsProvider);

    return PageScroll(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageIntro(
            eyebrow: l10n.caseFiles,
            title: l10n.documents,
            subtitle: l10n.documentsIntro,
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
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.buildEvidenceFile,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.addClearScan,
                        style: const TextStyle(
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
                    l10n.uploadPlanned,
                  ),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.lime,
                    foregroundColor: AppColors.forestDark,
                  ),
                  icon: const Icon(Icons.add_rounded),
                  tooltip: l10n.addDocumentShort,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SectionHeading(
            title: l10n.uploadedRecords,
            subtitle: l10n.syntheticSampleDocs,
          ),
          const SizedBox(height: 12),
          Panel(
            child: documentsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, stackTrace) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.documentsLoadError,
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.checkConnection,
                    style: const TextStyle(color: AppColors.muted),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => ref.invalidate(documentsProvider),
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(l10n.retry),
                  ),
                ],
              ),
              data: (documents) {
                if (documents.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      l10n.noDocuments,
                      style: const TextStyle(color: AppColors.muted),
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
