import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../auth/presentation/supabase_auth_dialog.dart';
import '../domain/land_case.dart';
import 'case_api_providers.dart';

class CasesPage extends ConsumerWidget {
  const CasesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authSessionProvider);
    final authService = ref.watch(supabaseAuthServiceProvider);

    if (!authService.isConfigured) {
      return _AccessNotice(
        title: l10n.liveCasesRequireSignIn,
        message: l10n.authSetupRequired,
      );
    }

    if (!auth.isSignedIn) {
      return _AccessNotice(
        title: l10n.liveCasesRequireSignIn,
        message: l10n.casesIntro,
        action: auth.isBusy
            ? const CircularProgressIndicator()
            : FilledButton.icon(
                onPressed: () async {
                  try {
                    await showSupabaseAuthDialog(context, ref);
                    if (ref.read(authSessionProvider).isSignedIn) {
                      ref.invalidate(casesProvider);
                    }
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l10n.caseLoadFailed)),
                      );
                    }
                  }
                },
                icon: const Icon(Icons.login_rounded),
                label: Text(l10n.signIn),
              ),
      );
    }

    final cases = ref.watch(casesProvider);
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(casesProvider);
        await ref.read(casesProvider.future);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 36),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.cases,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.casesIntro,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: () => _createCase(context, ref, l10n),
                icon: const Icon(Icons.add_rounded),
                label: Text(l10n.createCase),
              ),
            ],
          ),
          const SizedBox(height: 24),
          cases.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(36),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (error, stack) => _InlineError(
              message: l10n.caseLoadFailed,
              onRetry: () => ref.invalidate(casesProvider),
            ),
            data: (items) {
              if (items.isEmpty) {
                return _EmptyState(
                  icon: Icons.folder_open_outlined,
                  title: l10n.noCases,
                );
              }
              return Column(
                children: [
                  for (final item in items)
                    _CaseCard(
                      item: item,
                      onTap: item.status == 'active'
                          ? () => context.push('/cases/${item.id}/natham')
                          : null,
                      onDocuments: item.status == 'active'
                          ? () => context.push('/cases/${item.id}/documents')
                          : null,
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _createCase(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final controller = TextEditingController();
    final preferredLanguage =
        Localizations.localeOf(context).languageCode == 'ta' ? 'ta' : 'en';
    final title = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.createCase),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 160,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: l10n.caseTitle,
            hintText: l10n.caseTitleHint,
          ),
          onSubmitted: (value) => Navigator.of(dialogContext).pop(value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: Text(l10n.create),
          ),
        ],
      ),
    );
    controller.dispose();
    if (title == null || title.trim().isEmpty) return;

    try {
      await ref
          .read(caseRepositoryProvider)
          .createCase(title: title, preferredLanguage: preferredLanguage);
      ref.invalidate(casesProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.caseCreated)));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.caseCreateFailed)));
      }
    }
  }
}

class _CaseCard extends StatelessWidget {
  const _CaseCard({
    required this.item,
    required this.onTap,
    required this.onDocuments,
  });

  final LandCase item;
  final VoidCallback? onTap;
  final VoidCallback? onDocuments;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final status = item.status == 'active' ? l10n.caseOpen : l10n.caseArchived;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        leading: const CircleAvatar(child: Icon(Icons.folder_copy_outlined)),
        title: Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text('${item.role} · $status'),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: l10n.caseDocuments,
              onPressed: onDocuments,
              icon: const Icon(Icons.folder_open_outlined),
            ),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}

class _AccessNotice extends StatelessWidget {
  const _AccessNotice({
    required this.title,
    required this.message,
    this.action,
  });

  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.lock_outline_rounded, size: 36),
                  const SizedBox(height: 16),
                  Text(title, style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(message, textAlign: TextAlign.center),
                  if (action != null) ...[const SizedBox(height: 20), action!],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Icon(icon, size: 38, color: Theme.of(context).colorScheme.outline),
          const SizedBox(height: 12),
          Text(title, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        Text(message),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded),
          label: Text(l10n.retry),
        ),
      ],
    );
  }
}
