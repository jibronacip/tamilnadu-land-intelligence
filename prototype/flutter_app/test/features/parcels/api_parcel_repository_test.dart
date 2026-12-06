import 'package:flutter_test/flutter_test.dart';
import 'package:tamilnadu_land_intelligence/core/network/json_api.dart';
import 'package:tamilnadu_land_intelligence/features/parcels/data/api_parcel_repository.dart';

class FakeJsonApi implements JsonApi {
  Object? getResponse;
  Object? postResponse;
  String? lastGetPath;
  String? lastPostPath;
  Object? lastBody;

  @override
  Future<Object?> getJson(String path) async {
    lastGetPath = path;
    return getResponse;
  }

  @override
  Future<Object?> postJson(String path, {required Object body}) async {
    lastPostPath = path;
    lastBody = body;
    return postResponse;
  }

  @override
  Future<Object?> patchJson(String path, {required Object body}) async => null;

  @override
  Future<Object?> deleteJson(String path) async => null;
}

const caseId = '4b6f8c12-4a71-4b22-8f1d-4a4a6a7a8b9c';
const parcelId = '5c7d9e21-5b82-4c33-9a2e-5b5b7b8c9d0e';

Map<String, Object?> parcelJson() => {
      'id': parcelId,
      'caseId': caseId,
      'localityType': 'rural',
      'district': 'Villupuram',
      'revenueVillage': 'Sample Village',
      'createdAt': '2026-12-04T10:00:00.000Z',
      'identifiers': [
        {
          'id': '6d8e0f32-6c93-4d44-ab3f-6c6c8c9d0e1f',
          'system': 'survey_number',
          'rawValue': '142/3B',
          'normalizedValue': '142/3B',
        }
      ],
    };

void main() {
  test('loads parcels and preserves original survey identifier', () async {
    final api = FakeJsonApi()..getResponse = {'data': [parcelJson()]};
    final repository = ApiParcelRepository(api);

    final parcels = await repository.getParcels(caseId);

    expect(api.lastGetPath, 'cases/$caseId/parcels');
    expect(parcels.single.district, 'Villupuram');
    expect(parcels.single.identifiers.single.rawValue, '142/3B');
  });

  test('creates parcel with identifiers and optional locality fields', () async {
    final api = FakeJsonApi()..postResponse = {'data': parcelJson()};
    final repository = ApiParcelRepository(api);

    await repository.createParcel(
      caseId: caseId,
      localityType: 'rural',
      district: 'Villupuram',
      identifiers: const [
        {'system': 'survey_number', 'rawValue': '142/3B'}
      ],
    );

    expect(api.lastPostPath, 'cases/$caseId/parcels');
    expect(api.lastBody, {
      'localityType': 'rural',
      'district': 'Villupuram',
      'identifiers': [
        {'system': 'survey_number', 'rawValue': '142/3B'}
      ],
    });
  });

  test('rejects malformed case UUID before calling API', () async {
    final api = FakeJsonApi();
    final repository = ApiParcelRepository(api);

    await expectLater(
      repository.getParcels('not-a-uuid'),
      throwsArgumentError,
    );
    expect(api.lastGetPath, isNull);
  });
}
