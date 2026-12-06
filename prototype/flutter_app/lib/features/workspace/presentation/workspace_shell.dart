import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../l10n/app_localizations.dart';
import '../../../theme/app_theme.dart';
import '../../settings/presentation/locale_providers.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../auth/presentation/supabase_auth_dialog.dart';
import 'welcome_experience.dart';

class _Destination {
  const _Destination(this.label, this.icon);
  final String label;
  final IconData icon;
}

class WorkspaceShell extends ConsumerStatefulWidget {
  const WorkspaceShell({required this.navigationShell, super.key});
  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<WorkspaceShell> createState() => _WorkspaceShellState();
}

class _WorkspaceShellState extends ConsumerState<WorkspaceShell> {
  bool _checkingWelcome = false;
  bool _showWelcome = false;

  Future<void> _checkWelcome() async {
    if (_checkingWelcome || _showWelcome) return;
    _checkingWelcome = true;
    final seen =
        await SharedPreferencesAsync().getBool('nilam.welcome.completed.v1') ??
        false;
    if (mounted && !seen) setState(() => _showWelcome = true);
  }

  void _finishWelcome() {
    if (mounted) setState(() => _showWelcome = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final authService = ref.watch(supabaseAuthServiceProvider);
    final authState = ref.watch(authSessionProvider);
    ref.listen(authSessionProvider.select((value) => value.isSignedIn), (
      oldValue,
      signedIn,
    ) {
      if (signedIn) unawaited(_checkWelcome());
    });
    if (authState.isSignedIn && !_checkingWelcome && !_showWelcome) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkWelcome());
    }
    if (_showWelcome) return WelcomeExperience(onFinished: _finishWelcome);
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
        final current = widget.navigationShell.currentIndex;
        void selectDestination(int index) => widget.navigationShell.goBranch(
          index,
          initialLocation: index == current,
        );
        return Scaffold(
          body: SafeArea(
            child: Row(
              children: [
                if (wide)
                  _SideNavigation(
                    destinations: destinations,
                    selectedIndex: current,
                    onSelect: selectDestination,
                    onProfile: () => context.push('/profile'),
                  ),
                Expanded(
                  child: Column(
                    children: [
                      _TopBar(wide: wide, compact: constraints.maxWidth < 380),
                      Expanded(child: widget.navigationShell),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
                  height: 68,
                  selectedIndex: current < 3 ? current : 3,
                  onDestinationSelected: (index) {
                    if (index < 3) {
                      selectDestination(index);
                    } else {
                      _showMore(
                        context,
                        destinations,
                        current,
                        selectDestination,
                      );
                    }
                  },
                  backgroundColor: AppColors.surface,
                  indicatorColor: AppColors.mint,
                  destinations: [
                    NavigationDestination(
                      icon: const Icon(Icons.home_outlined),
                      selectedIcon: const Icon(Icons.home_rounded),
                      label: l10n.overview,
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.folder_copy_outlined),
                      selectedIcon: const Icon(Icons.folder_copy_rounded),
                      label: l10n.cases,
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.description_outlined),
                      selectedIcon: const Icon(Icons.description_rounded),
                      label: l10n.documents,
                    ),
                    NavigationDestination(
                      icon: Icon(
                        current >= 3
                            ? Icons.grid_view_rounded
                            : Icons.more_horiz,
                      ),
                      label: 'More',
                    ),
                  ],
                ),
        );
      },
    );
  }

  void _showMore(
    BuildContext context,
    List<_Destination> destinations,
    int current,
    ValueChanged<int> select,
  ) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Workspace tools',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                for (var i = 3; i < destinations.length; i++)
                  ListTile(
                    leading: Icon(
                      destinations[i].icon,
                      color: current == i ? AppColors.forest : AppColors.muted,
                    ),
                    title: Text(destinations[i].label),
                    trailing: current == i
                        ? const Icon(
                            Icons.check_circle,
                            color: AppColors.forest,
                          )
                        : const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      select(i);
                    },
                  ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.person_outline_rounded),
                  title: const Text('Your profile'),
                  subtitle: const Text('Personal details and land context'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    context.push('/profile');
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AuthenticationGate extends StatelessWidget {
  const _AuthenticationGate({required this.onAuthenticate});
  final VoidCallback onAuthenticate;

  @override
  Widget build(BuildContext context) => Scaffold(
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
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppColors.forest,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: const Icon(
                    Icons.landscape_rounded,
                    color: Colors.white,
                    size: 38,
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Welcome to Nilam',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Understand land records, connect evidence and make more informed decisions about property in Tamil Nadu.',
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

class _SideNavigation extends StatelessWidget {
  const _SideNavigation({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelect,
    required this.onProfile,
  });
  final List<_Destination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) => Container(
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
        const Padding(
          padding: EdgeInsets.fromLTRB(24, 0, 16, 12),
          child: Text(
            'WORKSPACE',
            style: TextStyle(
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
                        const Icon(
                          Icons.circle,
                          size: 7,
                          color: AppColors.forest,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Material(
            color: AppColors.canvas,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              onTap: onProfile,
              borderRadius: BorderRadius.circular(16),
              child: const Padding(
                padding: EdgeInsets.all(14),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: AppColors.mint,
                      child: Icon(
                        Icons.person_outline,
                        color: AppColors.forest,
                      ),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Your profile',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                          Text(
                            'Account and preferences',
                            style: TextStyle(
                              fontSize: 10,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right, color: AppColors.muted),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _TopBar extends ConsumerWidget {
  const _TopBar({required this.wide, required this.compact});
  final bool wide;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(
      authSessionProvider.select((session) => session.isPasswordRecovery),
      (previous, recovering) {
        if (recovering && previous != true) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) showPasswordRecoveryDialog(context, ref);
          });
        }
      },
    );
    final l10n = AppLocalizations.of(context);
    final authState = ref.watch(authSessionProvider);
    final email = ref.watch(supabaseAuthServiceProvider).currentUserEmail ?? '';
    return Container(
      height: 72,
      padding: EdgeInsets.symmetric(horizontal: wide ? 30 : 16),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          if (wide)
            Text(
              l10n.workspace,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.muted,
                fontWeight: FontWeight.w600,
              ),
            )
          else
            const Text(
              'NILAM',
              style: TextStyle(
                fontSize: 14,
                letterSpacing: 1.3,
                fontWeight: FontWeight.w900,
                color: AppColors.ink,
              ),
            ),
          const Spacer(),
          if (!compact)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.circle,
                    size: 7,
                    color: authState.isSignedIn
                        ? AppColors.forest
                        : AppColors.amber,
                  ),
                  const SizedBox(width: 7),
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
          PopupMenuButton<String>(
            tooltip: l10n.language,
            onSelected: (code) => ref
                .read(localeControllerProvider.notifier)
                .setLocale(Locale(code)),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'en', child: Text('English')),
              PopupMenuItem(value: 'ta', child: Text('தமிழ்')),
            ],
            child: const Padding(
              padding: EdgeInsets.all(10),
              child: Icon(Icons.translate_rounded, color: AppColors.ink),
            ),
          ),
          const SizedBox(width: 2),
          PopupMenuButton<String>(
            tooltip: 'Account',
            onSelected: (action) async {
              if (action == 'profile') {
                if (context.mounted) context.push('/profile');
              } else if (action == 'sign_out') {
                await ref.read(authSessionProvider.notifier).signOut();
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                enabled: false,
                child: SizedBox(
                  width: 180,
                  child: Text(
                    email.isEmpty ? 'Your account' : email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const PopupMenuItem(
                value: 'profile',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.person_outline),
                  title: Text('Your profile'),
                ),
              ),
              if (authState.isSignedIn)
                const PopupMenuItem(
                  value: 'sign_out',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.logout),
                    title: Text('Sign out'),
                  ),
                ),
            ],
            child: CircleAvatar(
              radius: 17,
              backgroundColor: AppColors.mint,
              child: Icon(
                Icons.person_rounded,
                color: AppColors.forest,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
