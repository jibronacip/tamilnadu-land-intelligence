import 'package:flutter_test/flutter_test.dart';
import 'package:tamilnadu_land_intelligence/features/auth/data/cognito_auth_service.dart';

void main() {
  group('CognitoAuthConfig', () {
    test('requires every public OIDC setting before enabling login', () {
      const incomplete = CognitoAuthConfig(
        issuer: 'https://issuer.example',
        clientId: 'public-client',
        redirectUri: '',
        apiAudience: 'https://api.example',
      );
      expect(incomplete.isConfigured, isFalse);
    });

    test('accepts a complete public-client configuration', () {
      const complete = CognitoAuthConfig(
        issuer: 'https://cognito-idp.ap-south-1.amazonaws.com/ap-south-1_example',
        clientId: 'public-client',
        redirectUri: 'com.example.tli:/oauth2redirect',
        apiAudience: 'https://api.example',
      );
      expect(complete.isConfigured, isTrue);
    });
  });
}
