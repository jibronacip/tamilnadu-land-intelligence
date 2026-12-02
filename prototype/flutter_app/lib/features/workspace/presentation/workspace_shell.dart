import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../theme/app_theme.dart';

class _Destination {
  const _Destination(this.label, this.icon);
  final String label;
  final IconData icon;
}

const _destinations = [
  _Destination('Overview', Icons.grid_view_rounded),
  _Destination('Documents', Icons.folder_open_rounded),
  _Destination('Evidence', Icons.account_tree_outlined),
  _Destination('Action plan', Icons.checklist_rounded),
];

class WorkspaceShell extends StatelessWidget {
  const WorkspaceShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 980;
      void selectDestination(int index) {
        navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        );
      }

      return Scaffold(
        body: SafeArea(
          child: Row(children: [
            if (wide)
              _SideNavigation(
                selectedIndex: navigationShell.currentIndex,
                onSelect: selectDestination,
              ),
            Expanded(
              child: Column(children: [
                _TopBar(wide: wide),
                Expanded(child: navigationShell),
              ]),
            ),
          ]),
        ),
        bottomNavigationBar: wide
            ? null
            : NavigationBar(
                height: 72,
                selectedIndex: navigationShell.currentIndex,
                onDestinationSelected: selectDestination,
                backgroundColor: AppColors.surface,
                indicatorColor: AppColors.mint,
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.grid_view_rounded),
                    label: 'Overview',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.folder_open_rounded),
                    label: 'Files',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.account_tree_outlined),
                    label: 'Evidence',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.checklist_rounded),
                    label: 'Actions',
                  ),
                ],
              ),
      );
    });
  }
}

class _SideNavigation extends StatelessWidget {
  const _SideNavigation(
      {required this.selectedIndex, required this.onSelect});
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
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
            child: Row(children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                    color: AppColors.forest,
                    borderRadius: BorderRadius.circular(13)),
                child: const Icon(Icons.landscape_rounded,
                    color: Colors.white, size: 22),
              ),
              const SizedBox(width: 11),
              const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('NILAM',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.4,
                            color: AppColors.ink)),
                    Text('LAND INTELLIGENCE',
                        style: TextStyle(
                            fontSize: 8,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w700,
                            color: AppColors.muted)),
                  ]),
            ]),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 0, 16, 12),
            child: Text('WORKSPACE',
                style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w800,
                    color: AppColors.muted)),
          ),
          for (var i = 0; i < _destinations.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
              child: Material(
                color: selectedIndex == i
                    ? AppColors.mint
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(13),
                child: InkWell(
                  onTap: () => onSelect(i),
                  borderRadius: BorderRadius.circular(13),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 13, vertical: 13),
                    child: Row(children: [
                      Icon(_destinations[i].icon,
                          size: 19,
                          color: selectedIndex == i
                              ? AppColors.forest
                              : AppColors.muted),
                      const SizedBox(width: 12),
                      Text(_destinations[i].label,
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: selectedIndex == i
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: selectedIndex == i
                                  ? AppColors.forestDark
                                  : AppColors.muted)),
                      if (selectedIndex == i) ...[
                        const Spacer(),
                        Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                                color: AppColors.forest,
                                shape: BoxShape.circle)),
                      ],
                    ]),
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
                borderRadius: BorderRadius.circular(16)),
            child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.shield_outlined,
                      color: AppColors.forest, size: 20),
                  SizedBox(height: 9),
                  Text('Evidence first.',
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                          fontSize: 13)),
                  SizedBox(height: 4),
                  Text(
                      'Your records stay organised. This platform does not certify property title.',
                      style: TextStyle(
                          fontSize: 11,
                          height: 1.4,
                          color: AppColors.muted)),
                ]),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.wide});
  final bool wide;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 76,
      padding: EdgeInsets.symmetric(horizontal: wide ? 34 : 20),
      decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(bottom: BorderSide(color: AppColors.line))),
      child: Row(children: [
        if (!wide) ...[
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
                color: AppColors.forest,
                borderRadius: BorderRadius.circular(11)),
            child: const Icon(Icons.landscape_rounded,
                color: Colors.white, size: 19),
          ),
          const SizedBox(width: 9),
          const Text('NILAM',
              style: TextStyle(
                  fontSize: 14,
                  letterSpacing: 1.3,
                  fontWeight: FontWeight.w900,
                  color: AppColors.ink)),
        ] else
          const Text('Property workspace',
              style: TextStyle(
                  fontSize: 13,
                  color: AppColors.muted,
                  fontWeight: FontWeight.w600)),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          decoration: BoxDecoration(
              color: AppColors.canvas,
              borderRadius: BorderRadius.circular(30)),
          child: const Row(children: [
            Icon(Icons.science_outlined,
                size: 15, color: AppColors.forest),
            SizedBox(width: 6),
            Text('DEMO DATA',
                style: TextStyle(
                    fontSize: 9,
                    letterSpacing: 1,
                    fontWeight: FontWeight.w900,
                    color: AppColors.forest)),
          ]),
        ),
        const SizedBox(width: 12),
        IconButton(
          onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content: Text('Prototype profile. Account features are not connected.'))),
          tooltip: 'Profile',
          style: IconButton.styleFrom(backgroundColor: AppColors.canvas),
          icon: const Icon(Icons.person_outline_rounded,
              color: AppColors.ink, size: 19),
        ),
      ]),
    );
  }
}

