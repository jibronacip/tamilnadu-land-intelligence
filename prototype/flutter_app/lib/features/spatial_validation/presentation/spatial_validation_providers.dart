import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client_provider.dart';
import '../data/api_spatial_validation_repository.dart';

final spatialValidationRepositoryProvider =
    Provider<SpatialValidationRepository>((ref) {
  return ApiSpatialValidationRepository(ref.watch(apiClientProvider));
});

final spatialValidationReportsProvider =
    FutureProvider.family((ref, String caseId) {
  return ref.watch(spatialValidationRepositoryProvider).getReports(caseId);
});

final spatialValidationReportDetailProvider = FutureProvider.family(
  (ref, ({String caseId, String reportId}) key) {
    return ref.watch(spatialValidationRepositoryProvider).getReport(
          caseId: key.caseId,
          reportId: key.reportId,
        );
  },
);
