import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client_provider.dart';
import '../data/api_identifier_correlation_repository.dart';

final identifierCorrelationRepositoryProvider =
    Provider<IdentifierCorrelationRepository>((ref) {
  return ApiIdentifierCorrelationRepository(ref.watch(apiClientProvider));
});

final identifierCorrelationsProvider =
    FutureProvider.family((ref, String caseId) {
  return ref.watch(identifierCorrelationRepositoryProvider)
      .getCorrelations(caseId);
});
