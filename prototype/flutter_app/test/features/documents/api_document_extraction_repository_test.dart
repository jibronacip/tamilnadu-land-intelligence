import 'package:flutter_test/flutter_test.dart';
import 'package:tamilnadu_land_intelligence/core/network/json_api.dart';
import 'package:tamilnadu_land_intelligence/features/documents/data/api_document_extraction_repository.dart';
import 'package:tamilnadu_land_intelligence/features/documents/domain/document_extraction.dart';

class _JsonApi implements JsonApi {
  Object? getResponse;
  Object? postResponse;
  String? getPath;
  String? postPath;
  Object? postBody;
  @override
  Future<Object?> getJson(String path) async {
    getPath = path;
    return getResponse;
  }

  @override
  Future<Object?> postJson(String path, {required Object body}) async {
    postPath = path;
    postBody = body;
    return postResponse;
  }

  @override
  Future<Object?> patchJson(String path, {required Object body}) async =>
      throw UnimplementedError();
  @override
  Future<Object?> deleteJson(String path) async => throw UnimplementedError();
}

Map<String, Object?> _reviewEvent({String action = 'confirmed'}) => {
  'id': 'review-1',
  'action': action,
  'reviewerUserId': 'user-1',
  'createdAt': '2026-12-06T10:00:00Z',
  'fieldKey': 'survey_number',
};

void main() {
  test('parses extraction runs, empty pages and fields from the API', () async {
    final api = _JsonApi()
      ..getResponse = {
        'data': {'runs': [], 'pages': [], 'fields': []},
      };
    final bundle = await ApiDocumentExtractionRepository(
      api,
    ).getExtractions(caseId: 'case/1', documentVersionId: 'version 1');
    expect(bundle.runs, isEmpty);
    expect(bundle.pages, isEmpty);
    expect(bundle.fields, isEmpty);
    expect(api.getPath, 'cases/case%2F1/documents/version%201/extractions');
  });

  test('rejects malformed extraction response data', () async {
    final api = _JsonApi()
      ..getResponse = {
        'data': {'runs': []},
      };
    await expectLater(
      ApiDocumentExtractionRepository(
        api,
      ).getExtractions(caseId: 'case-1', documentVersionId: 'version-1'),
      throwsFormatException,
    );
  });

  test(
    'submits a confirmation with field classification and encoded provenance path',
    () async {
      final api = _JsonApi()..postResponse = {'data': _reviewEvent()};
      final event = await ApiDocumentExtractionRepository(api).submitReview(
        caseId: 'case/1',
        documentVersionId: 'version 1',
        extractionRunId: 'run/1',
        fieldId: 'field 1',
        action: FieldReviewAction.confirmed,
        fieldKey: 'survey_number',
      );
      expect(event.action, FieldReviewAction.confirmed);
      expect(
        api.postPath,
        'cases/case%2F1/documents/version%201/extractions/run%2F1/fields/field%201/reviews',
      );
      expect(api.postBody, {
        'action': 'confirmed',
        'fieldKey': 'survey_number',
      });
    },
  );

  test('requires a replacement value for a correction', () async {
    final api = _JsonApi();
    await expectLater(
      ApiDocumentExtractionRepository(api).submitReview(
        caseId: 'case-1',
        documentVersionId: 'version-1',
        extractionRunId: 'run-1',
        fieldId: 'field-1',
        action: FieldReviewAction.corrected,
      ),
      throwsArgumentError,
    );
    expect(api.postPath, isNull);
  });

  test('rejects unknown human field classifications', () async {
    final api = _JsonApi();
    await expectLater(
      ApiDocumentExtractionRepository(api).submitReview(
        caseId: 'case-1',
        documentVersionId: 'version-1',
        extractionRunId: 'run-1',
        fieldId: 'field-1',
        action: FieldReviewAction.confirmed,
        fieldKey: 'owner_guess',
      ),
      throwsArgumentError,
    );
    expect(api.postPath, isNull);
  });
}
