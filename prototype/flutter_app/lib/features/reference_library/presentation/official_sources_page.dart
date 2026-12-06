import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../l10n/app_localizations.dart';
import '../domain/official_source.dart';
import 'official_sources_providers.dart';

class OfficialSourcesPage extends ConsumerStatefulWidget {
  const OfficialSourcesPage({super.key});

  @override
  ConsumerState<OfficialSourcesPage> createState() =>
      _OfficialSourcesPageState();
}

class _OfficialSourcesPageState extends ConsumerState<OfficialSourcesPage> {
  final _searchController = TextEditingController();
  OfficialSourceCategory? _category;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final sources = ref.watch(officialSourcesProvider);
    return Scaffold(
      body: sources.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off_outlined, size: 36),
                const SizedBox(height: 12),
                Text(
                  l10n.officialSourcesLoadFailed,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => ref.invalidate(officialSourcesProvider),
                  icon: const Icon(Icons.refresh),
                  label: Text(l10n.retry),
                ),
              ],
            ),
          ),
        ),
        data: (items) => _buildSourceList(context, items),
      ),
    );
  }

  Widget _buildSourceList(BuildContext context, List<OfficialSource> sources) {
    final l10n = AppLocalizations.of(context);
    final tamil = Localizations.localeOf(context).languageCode == 'ta';
    final query = _searchController.text.trim().toLowerCase();
    final filtered = sources
        .where((source) {
          final categoryMatches =
              _category == null || source.category == _category;
          final searchable = [
            source.titleEn,
            source.titleTa,
            source.authorityEn,
            source.authorityTa,
            source.summaryEn,
            source.summaryTa,
            ...source.searchTerms,
          ].join(' ').toLowerCase();
          return categoryMatches &&
              (query.isEmpty || searchable.contains(query));
        })
        .toList(growable: false);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(officialSourcesProvider);
        await ref.read(officialSourcesProvider.future);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        children: [
          Text(
            l10n.officialSourcesTitle,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          Text(l10n.officialSourcesIntro),
          const SizedBox(height: 16),
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: l10n.officialSourcesSearch,
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: l10n.clearSearch,
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.clear),
                    ),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _filterChip(l10n.allSources, null),
              _filterChip(
                l10n.landRecordSources,
                OfficialSourceCategory.landRecords,
              ),
              _filterChip(
                l10n.citizenServiceSources,
                OfficialSourceCategory.citizenServices,
              ),
              _filterChip(l10n.lawSources, OfficialSourceCategory.law),
              _filterChip(
                l10n.guidanceSources,
                OfficialSourceCategory.guidance,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            l10n.sourcesCount(filtered.length),
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 8),
          if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 36),
              child: Center(child: Text(l10n.noSourcesFound)),
            ),
          for (final source in filtered)
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      source.titleFor(tamil),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      source.authorityFor(tamil),
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                    const SizedBox(height: 10),
                    Text(source.summaryFor(tamil)),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(
                          context,
                        ).colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.sourceCaution,
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(source.cautionFor(tamil)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l10n.sourceVersion(source.versionNumber),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Text(
                      l10n.sourceCheckedOn(
                        MaterialLocalizations.of(
                          context,
                        ).formatMediumDate(source.checkedOn),
                      ),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (source.publicationDate != null)
                      Text(
                        l10n.sourcePublishedOn(
                          MaterialLocalizations.of(
                            context,
                          ).formatMediumDate(source.publicationDate!),
                        ),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    const SizedBox(height: 8),
                    SelectableText(
                      source.url,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => _openSource(source.url),
                          icon: const Icon(Icons.open_in_new, size: 18),
                          label: Text(l10n.openOfficialSource),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: source.url));
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(l10n.sourceLinkCopied)),
                            );
                          },
                          icon: const Icon(Icons.copy, size: 18),
                          label: Text(l10n.copyLink),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 8),
          Text(
            l10n.officialSourcesDisclaimer,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String label, OfficialSourceCategory? category) =>
      FilterChip(
        label: Text(label),
        selected: _category == category,
        onSelected: (_) => setState(() => _category = category),
      );

  Future<void> _openSource(String value) async {
    final uri = Uri.tryParse(value);
    if (uri == null || !uri.hasScheme || uri.scheme != 'https') return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
