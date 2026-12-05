import 'package:flutter_test/flutter_test.dart';
import 'package:tamilnadu_land_intelligence/core/network/json_api.dart';
import 'package:tamilnadu_land_intelligence/features/cases/data/api_case_repository.dart';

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

Map<String, Object?> caseJson({
  String id = '4b6f8c12-4a71-4b22-8f1d-4a4a6a7a8b9c',
}) =>
    {
      'id': id,
      'title': 'My land',
      'status': 'active',
      'role': 'owner',
      'createdAt': '2026-12-04T10:00:00.000Z',
      'updatedAt': '2026-12-04T10:00:00.000Z',
      'preferredLanguage': 'ta',
    };

void main() {
  test('lists only typed cases from the data envelope', () async {
    final api = FakeJsonApi()..getResponse = {'data': [caseJson()]};
    final repository = ApiCaseRepository(api);

    final cases = await repository.getCases();

    expect(api.lastGetPath, 'cases');
    expect(cases.single.title, 'My land');
    expect(cases.single.role, 'owner');
    expect(cases.single.preferredLanguage, 'ta');
  });

  test('creates a case with supported optional fields', () async {
    final api = FakeJsonApi()..postResponse = {'data': caseJson()};
    final repository = ApiCaseRepository(api);

    final created = await repository.createCase(
      title: '  My land  ',
      preferredLanguage: 'ta',
    );

    expect(api.lastPostPath, 'cases');
    expect(api.lastBody, {'title': 'My land', 'preferredLanguage': 'ta'});
    expect(created.id, caseJson()['id']);
  });

  test('rejects blank case titles before making a request', () async {
    final api = FakeJsonApi();
    final repository = ApiCaseRepository(api);

    expect(
      () => repository.createCase(title: '  '),
      throwsArgumentError,
    );
    expect(api.lastPostPath, isNull);
  });

  test('rejects malformed case response data', () async {
    final api = FakeJsonApi()..getResponse = {'data': 'not-a-list'};
    final repository = ApiCaseRepository(api);

    await expectLater(
      repository.getCases(),
      throwsA(isA<FormatException>()),
    );
  });
}
