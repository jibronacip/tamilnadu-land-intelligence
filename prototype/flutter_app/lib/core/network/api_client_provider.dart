import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/auth_providers.dart';
import 'api_client.dart';
import 'api_config.dart';

final apiConfigProvider = Provider<ApiConfig>(
  (ref) => ApiConfig.fromEnvironment,
);

final apiClientProvider = Provider<ApiClient>((ref) {
  final config = ref.watch(apiConfigProvider);
  final auth = ref.watch(supabaseAuthServiceProvider);
  final client = ApiClient(
    config: config,
    readAccessToken: auth.readAccessToken,
  );
  ref.onDispose(client.close);
  return client;
});
