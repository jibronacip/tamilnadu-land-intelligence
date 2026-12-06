import 'package:flutter_test/flutter_test.dart';
import 'package:tamilnadu_land_intelligence/core/network/api_client.dart';
import 'package:tamilnadu_land_intelligence/core/network/api_config.dart';
import 'package:tamilnadu_land_intelligence/features/reference_library/data/official_sources_repository.dart';
import 'package:tamilnadu_land_intelligence/features/reference_library/domain/official_source.dart';

class _Transport implements ApiTransport {
  _Transport(this.body);
  final String body;
  Map<String, String>? headers;

  @override
  Future<ApiTransportResponse> send({
    required Uri uri,
    required String method,
    required Map<String, String> headers,
    String? body,
  }) async {
    this.headers = headers;
    return ApiTransportResponse(
      statusCode: 200,
      headers: const {},
      body: this.body,
    );
  }

  @override
  void close() {}
}

void main() {
  test(
    'parses versioned bilingual source records from the public API',
    () async {
      final transport = _Transport('''
      {"data":[{
        "id":"esevai-service-list",
        "canonicalUrl":"https://tnesevai.tn.gov.in/citizen/EsevaiServiceList.html",
        "versionNumber":2,
        "sourceType":"service_catalogue",
        "category":"citizen_services",
        "authorityEn":"Tamil Nadu e-Governance Agency",
        "authorityTa":"தமிழ்நாடு மின் ஆளுமை முகமை",
        "titleEn":"e-Sevai land service catalogue",
        "titleTa":"இ-சேவை நிலச் சேவை பட்டியல்",
        "summaryEn":"Land services",
        "summaryTa":"நிலச் சேவைகள்",
        "cautionEn":"Check the live service.",
        "cautionTa":"நேரடி சேவையைச் சரிபார்க்கவும்.",
        "jurisdiction":"Tamil Nadu, India",
        "publicationDate":null,
        "checkedAt":"2026-12-06",
        "searchTerms":["REV-501"],
        "contentStatus":"metadata_only",
        "contentSha256":null
      }]}
    ''');
      final api = ApiClient(
        config: const ApiConfig(baseUrl: 'https://api.example.test/api/v1'),
        readAccessToken: () async => null,
        transport: transport,
      );

      final sources = await OfficialSourcesRepository(api).getSources();

      expect(sources, hasLength(1));
      expect(sources.single.versionNumber, 2);
      expect(sources.single.category.name, 'citizenServices');
      expect(sources.single.titleTa, 'இ-சேவை நிலச் சேவை பட்டியல்');
      expect(sources.single.searchTerms, ['REV-501']);
      expect(transport.headers, {'accept': 'application/json'});
    },
  );

  test('rejects an invalid source category instead of guessing', () {
    expect(
      () =>
          OfficialSource.fromJson({'id': 'bad-source', 'category': 'unknown'}),
      throwsFormatException,
    );
  });
}
