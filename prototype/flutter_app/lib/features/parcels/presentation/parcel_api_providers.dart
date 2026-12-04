import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client_provider.dart';
import '../data/api_parcel_repository.dart';

final parcelRepositoryProvider = Provider<ParcelRepository>((ref) {
  return ApiParcelRepository(ref.watch(apiClientProvider));
});

final parcelsProvider = FutureProvider.family((ref, String caseId) {
  return ref.watch(parcelRepositoryProvider).getParcels(caseId);
});
