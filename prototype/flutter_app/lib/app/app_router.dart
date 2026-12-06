import 'package:go_router/go_router.dart';

import '../features/workspace/presentation/workspace_pages.dart';
import '../features/workspace/presentation/workspace_shell.dart';
import '../features/documents/presentation/document_viewer_page.dart';
import '../features/documents/presentation/case_documents_page.dart';
import '../features/documents/presentation/document_extraction_review_page.dart';
import '../features/natham_investigation/presentation/natham_investigation_page.dart';
import '../features/reference_library/presentation/official_sources_page.dart';
import '../features/profile/presentation/profile_page.dart';

final appRouter = GoRouter(
  initialLocation: '/overview',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          WorkspaceShell(navigationShell: navigationShell),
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
              path: '/cases',
              builder: (context, state) => const CasesPage(),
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
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/sources',
              builder: (context, state) => const OfficialSourcesPage(),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '/cases/:caseId/documents',
      builder: (context, state) =>
          CaseDocumentsPage(caseId: state.pathParameters['caseId']!),
    ),
    GoRoute(
      path: '/cases/:caseId/natham/:investigationId',
      builder: (context, state) => NathamInvestigationDetailPage(
        caseId: state.pathParameters['caseId']!,
        investigationId: state.pathParameters['investigationId']!,
      ),
    ),
    GoRoute(
      path: '/cases/:caseId/natham',
      builder: (context, state) =>
          NathamInvestigationPage(caseId: state.pathParameters['caseId']!),
    ),
    GoRoute(
      path: '/cases/:caseId/documents/:documentVersionId/extractions',
      builder: (context, state) => DocumentExtractionReviewPage(
        caseId: state.pathParameters['caseId']!,
        documentVersionId: state.pathParameters['documentVersionId']!,
      ),
    ),
    GoRoute(path: '/profile', builder: (context, state) => const ProfilePage()),
    GoRoute(
      path: '/document/:documentId',
      builder: (context, state) =>
          DocumentViewerPage(documentId: state.pathParameters['documentId']!),
    ),
  ],
);
