import 'package:flutter_test/flutter_test.dart';
import 'package:tamilnadu_land_intelligence/features/auth/data/supabase_auth_service.dart';

void main() {
  group('SupabaseAuthConfig', () {
    test('requires both the project URL and publishable key', () {
      const incomplete = SupabaseAuthConfig(
        url: 'https://project-ref.supabase.co',
        publishableKey: '',
      );
      expect(incomplete.isConfigured, isFalse);
    });

    test('accepts the public mobile configuration', () {
      const complete = SupabaseAuthConfig(
        url: 'https://project-ref.supabase.co',
        publishableKey: 'sb_publishable_example',
      );
      expect(complete.isConfigured, isTrue);
    });

    test('supports a distinct redirect URI for the pilot application', () {
      const pilot = SupabaseAuthConfig(
        url: 'https://project-ref.supabase.co',
        publishableKey: 'sb_publishable_example',
        authRedirectUrl:
            'com.jibronacip.tamilnadulandintelligence.pilot://auth-callback',
      );
      expect(
        pilot.authRedirectUrl,
        'com.jibronacip.tamilnadulandintelligence.pilot://auth-callback',
      );
      expect(
        const SupabaseAuthConfig(url: '', publishableKey: '').authRedirectUrl,
        SupabaseAuthConfig.defaultAuthRedirectUrl,
      );
    });
  });
}
