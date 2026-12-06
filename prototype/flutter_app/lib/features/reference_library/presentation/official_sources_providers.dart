import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client_provider.dart';
import '../data/official_sources_repository.dart';
import '../domain/official_source.dart';

final officialSourcesRepositoryProvider = Provider<OfficialSourcesRepository>(
  (ref) => OfficialSourcesRepository(ref.watch(apiClientProvider)),
);

final officialSourcesProvider = FutureProvider<List<OfficialSource>>((ref) {
  final config = ref.watch(apiConfigProvider);
  if (!config.isConfigured) {
    return officialSources;
  }
  return ref.watch(officialSourcesRepositoryProvider).getSources();
});
