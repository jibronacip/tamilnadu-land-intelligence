import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfrx/pdfrx.dart';

import 'app/app.dart';
import 'features/auth/data/supabase_auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseAuthService.initializeIfConfigured();
  await pdfrxFlutterInitialize();
  runApp(const ProviderScope(child: LandIntelligenceApp()));
}
