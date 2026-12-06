import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../../theme/app_theme.dart';
import '../../settings/presentation/locale_providers.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../auth/presentation/supabase_auth_dialog.dart';

class _Destination {
  const _Destination(this.label, this.icon);
  final String label;
  final IconData icon;
}

class WorkspaceShell extends ConsumerWidget {
  const WorkspaceShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final authService = ref.watch(supabaseAuthServiceProvider);
    final authState = ref.watch(authSessionProvider);
    if (authService.isConfigured && !authState.isSignedIn) {
      return _AuthenticationGate(
        onAuthenticate: () => showSupabaseAuthDialog(context, ref),
      );
    }
    final destinations = [
      _Destination(l10n.overview, Icons.grid_view_rounded),
      _Destination(l10n.cases, Icons.folder_copy_outlined),
      _Destination(l10n.documents, Icons.folder_open_rounded),
      _Destination(l10n.evidence, Icons.account_tree_outlined),
      _Destination(l10n.actionPlan, Icons.checklist_rounded),
      _Destination(l10n.officialSourcesNav, Icons.menu_book_outlined),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 980;
        void selectDestination(int index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        }

        return Scaffold(
          body: SafeArea(
            child: Row(
              children: [
                if (wide)
                  _SideNavigation(
                    destinations: destinations,
                    selectedIndex: navigationShell.currentIndex,
                    onSelect: selectDestination,
                  ),
                Expanded(
                  child: Column(
                    children: [
                      _TopBar(wide: wide, compact: constraints.maxWidth < 380),
                      Expanded(child: navigationShell),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
                  height: 72,
                  labelBehavior: constraints.maxWidth < 380
                      ? NavigationDestinationLabelBehavior.onlyShowSelected
                      : NavigationDestinationLabelBehavior.alwaysShow,
                  selectedIndex: navigationShell.currentIndex,
                  onDestinationSelected: selectDestination,
                  backgroundColor: AppColors.surface,
                  indicatorColor: AppColors.mint,
                  destinations: [
                    NavigationDestination(
                      icon: const Icon(Icons.grid_view_rounded),
                      label: l10n.overview,
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.folder_copy_outlined),
                      label: l10n.cases,
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.folder_open_rounded),
                      label: l10n.files,
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.account_tree_outlined),
                      label: l10n.evidence,
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.checklist_rounded),
                      label: l10n.actions,
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.menu_book_outlined),
                      label: l10n.officialSourcesNav,
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class _AuthenticationGate extends StatelessWidget {
  const _AuthenticationGate({required this.onAuthenticate});

  final VoidCallback onAuthenticate;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: AppColors.forest,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(
                      Icons.landscape_rounded,
                      color: Colors.white,
                      size: 34,
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'Welcome to Nilam',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.ink,
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Sign in or create your account to access your land intelligence workspace.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted, height: 1.5),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: onAuthenticate,
                      icon: const Icon(Icons.lock_open_rounded),
                      label: const Text('Sign in or create account'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SideNavigation extends StatelessWidget {
  const _SideNavigation({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelect,
  });

  final List<_Destination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      width: 244,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(right: BorderSide(color: AppColors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 20, 34),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.forest,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(
                    Icons.landscape_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 11),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'NILAM',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.4,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      'LAND INTELLIGENCE',
                      style: TextStyle(
                        fontSize: 8,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w700,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 16, 12),
            child: Text(
              l10n.workspaceLabel,
              style: const TextStyle(
                fontSize: 10,
                letterSpacing: 1.4,
                fontWeight: FontWeight.w800,
                color: AppColors.muted,
              ),
            ),
          ),
          for (var i = 0; i < destinations.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
              child: Material(
                color: selectedIndex == i ? AppColors.mint : Colors.transparent,
                borderRadius: BorderRadius.circular(13),
                child: InkWell(
                  onTap: () => onSelect(i),
                  borderRadius: BorderRadius.circular(13),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 13,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          destinations[i].icon,
                          size: 19,
                          color: selectedIndex == i
                              ? AppColors.forest
                              : AppColors.muted,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            destinations[i].label,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: selectedIndex == i
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: selectedIndex == i
                                  ? AppColors.forestDark
                                  : AppColors.muted,
                            ),
                          ),
                        ),
                        if (selectedIndex == i)
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: AppColors.forest,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const Spacer(),
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: AppColors.canvas,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.shield_outlined,
                  color: AppColors.forest,
                  size: 20,
                ),
                const SizedBox(height: 9),
                Text(
                  l10n.evidenceFirst,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.titleDisclaimer,
                  style: const TextStyle(
                    fontSize: 11,
                    height: 1.4,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends ConsumerWidget {
  const _TopBar({required this.wide, required this.compact});
  final bool wide;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(
      authSessionProvider.select((session) => session.isPasswordRecovery),
      (previous, isRecovering) {
        if (isRecovering && previous != true) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) showPasswordRecoveryDialog(context, ref);
          });
        }
      },
    );
    final l10n = AppLocalizations.of(context);
    final currentLocale = Localizations.localeOf(context).languageCode;
    final authState = ref.watch(authSessionProvider);
    final authService = ref.watch(supabaseAuthServiceProvider);

    return Container(
      height: 76,
      padding: EdgeInsets.symmetric(horizontal: wide ? 34 : 20),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          if (!wide) ...[
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.forest,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.landscape_rounded,
                color: Colors.white,
                size: 19,
              ),
            ),
            const SizedBox(width: 9),
            const Text(
              'NILAM',
              style: TextStyle(
                fontSize: 14,
                letterSpacing: 1.3,
                fontWeight: FontWeight.w900,
                color: AppColors.ink,
              ),
            ),
          ] else
            Text(
              l10n.workspace,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          const Spacer(),
          if (!compact) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.science_outlined,
                    size: 15,
                    color: AppColors.forest,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    authState.isSignedIn ? l10n.liveData : l10n.demoData,
                    style: const TextStyle(
                      fontSize: 9,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w900,
                      color: AppColors.forest,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
          ],
          PopupMenuButton<String>(
            tooltip: l10n.language,
            initialValue: currentLocale,
            onSelected: (languageCode) async {
              await ref
                  .read(localeControllerProvider.notifier)
                  .setLocale(Locale(languageCode));
              if (context.mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(l10n.languageChanged)));
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'en',
                child: Row(
                  children: [
                    const Text('English'),
                    if (currentLocale == 'en') ...[
                      const Spacer(),
                      const Icon(Icons.check, size: 18),
                    ],
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'ta',
                child: Row(
                  children: [
                    const Text('தமிழ்'),
                    if (currentLocale == 'ta') ...[
                      const Spacer(),
                      const Icon(Icons.check, size: 18),
                    ],
                  ],
                ),
              ),
            ],
            child: Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.translate_rounded,
                color: AppColors.ink,
                size: 19,
              ),
            ),
          ),
          if (!compact) const SizedBox(width: 4),
          if (!compact)
            PopupMenuButton<String>(
              tooltip: l10n.profile,
              onSelected: (action) async {
                try {
                  if (action == 'sign_in') {
                    await showSupabaseAuthDialog(context, ref);
                  } else if (action == 'sign_out') {
                    await ref.read(authSessionProvider.notifier).signOut();
                  } else {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Authentication is not configured yet. The sample workspace remains available.',
                          ),
                        ),
                      );
                    }
                    return;
                  }
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          action == 'sign_in'
                              ? 'Signed in successfully.'
                              : 'Local session cleared.',
                        ),
                      ),
                    );
                  }
                } catch (error) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Authentication failed: $error')),
                    );
                  }
                }
              },
              itemBuilder: (context) => [
                if (authState.isSignedIn)
                  const PopupMenuItem(
                    value: 'sign_out',
                    child: Text('Sign out'),
                  )
                else
                  PopupMenuItem(
                    value: authService.isConfigured
                        ? 'sign_in'
                        : 'setup_pending',
                    enabled: !authState.isBusy,
                    child: Text(
                      authService.isConfigured
                          ? 'Sign in'
                          : 'Authentication setup pending',
                    ),
                  ),
              ],
              child: Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: AppColors.canvas,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  authState.isSignedIn
                      ? Icons.account_circle_rounded
                      : Icons.person_outline_rounded,
                  color: AppColors.ink,
                  size: 19,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
