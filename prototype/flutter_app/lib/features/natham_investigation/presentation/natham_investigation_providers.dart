import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client_provider.dart';
import '../data/api_natham_investigation_repository.dart';

final nathamInvestigationRepositoryProvider =
    Provider<NathamInvestigationRepository>((ref) {
  return ApiNathamInvestigationRepository(ref.watch(apiClientProvider));
});

final nathamInvestigationsProvider =
    FutureProvider.family((ref, String caseId) {
  return ref
      .watch(nathamInvestigationRepositoryProvider)
      .getInvestigations(caseId);
});

final nathamInvestigationProvider = FutureProvider.family(
  (ref, ({String caseId, String investigationId}) key) {
    return ref.watch(nathamInvestigationRepositoryProvider).getInvestigation(
          caseId: key.caseId,
          investigationId: key.investigationId,
        );
  },
);
