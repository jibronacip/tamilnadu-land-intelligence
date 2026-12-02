import 'package:go_router/go_router.dart';

import '../features/workspace/presentation/workspace_pages.dart';
import '../features/workspace/presentation/workspace_shell.dart';

final appRouter = GoRouter(
  initialLocation: '/overview',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) => WorkspaceShell(
        navigationShell: navigationShell,
      ),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/overview',
              builder: (context, state) => const OverviewPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/documents',
              builder: (context, state) => const DocumentsPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/evidence',
              builder: (context, state) => const EvidencePage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/actions',
              builder: (context, state) => const ActionPlanPage(),
            ),
          ],
        ),
      ],
    ),
  ],
);
