import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client_provider.dart';
import '../data/api_case_repository.dart';

final caseRepositoryProvider = Provider<CaseRepository>((ref) {
  return ApiCaseRepository(ref.watch(apiClientProvider));
});

final casesProvider = FutureProvider((ref) {
  return ref.watch(caseRepositoryProvider).getCases();
});

final caseDetailProvider = FutureProvider.family((ref, String caseId) {
  return ref.watch(caseRepositoryProvider).getCase(caseId);
});
