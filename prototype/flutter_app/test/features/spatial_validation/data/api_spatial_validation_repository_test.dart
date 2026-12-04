import 'package:flutter_test/flutter_test.dart';

import 'package:tamilnadu_land_intelligence/core/network/json_api.dart';
import 'package:tamilnadu_land_intelligence/features/spatial_validation/data/api_spatial_validation_repository.dart';

class _FakeJsonApi implements JsonApi {
  Object? getResponse;
  Object? postResponse;
  String? lastGetPath;
  String? lastPostPath;
  Object? lastPostBody;

  @override
  Future<Object?> getJson(String path) async {
    lastGetPath = path;
    return getResponse;
  }

  @override
  Future<Object?> postJson(String path, {required Object body}) async {
    lastPostPath = path;
    lastPostBody = body;
    return null;
  }

  @override
  Future<Object?> deleteJson(String path) async => null;
}

const caseId = 'a6e8c3e1-04e6-49e0-9c4d-1d55d1a4a911';
const reportId = 'a3d36e9c-7a7a-47b2-9b8e-c4e64d2b29a1';

void main() {
  group('ApiSpatialValidationRepository', () {
    test('parses report list summaries and checksum-bound counts', () async {
      final api = _FakeJsonApi()
        ..getResponse = {
          'data': [
            {
              'id': reportId,
              'datasetId': 'synthetic-demo',
              'sourceSha256': 'a' * 64,
              'outcome': 'review_required',
              'stage': 'topology',
              'createdAt': '2026-12-05T01:00:00Z',
              'counts': {
                'totalFeatures': 2,
                'valid': 1,
                'invalid': 1,
                'preflightIssues': 0,
              },
            },
          ],
        };

      final repository = ApiSpatialValidationRepository(api);
      final reports = await repository.getReports(caseId);

      expect(api.lastGetPath, 'cases/$caseId/spatial-validation-reports');
      expect(reports, hasLength(1));
      expect(reports.single.invalidFeatures, 1);
      expect(reports.single.sourceSha256, List.filled(64, 'a').join());
    });

    test('parses detail, feature identifiers and append-only review history', () async {
      final api = _FakeJsonApi()
        ..getResponse = {
          'data': {
            'id': reportId,
            'datasetId': 'synthetic-demo',
            'sourceSha256': 'b' * 64,
            'outcome': 'review_required',
            'stage': 'topology',
            'createdAt': '2026-12-05T01:00:00Z',
            'report': {
              'counts': {
                'totalFeatures': 1,
                'valid': 0,
                'invalid': 1,
                'preflightIssues': 0,
              },
              'dataset': {'datasetId': 'synthetic-demo'},
              'features': [
                {
                  'featureId': '142/3A',
                  'status': 'invalid',
                  'reviewState': 'pending_review',
                  'geometryType': 'ST_Polygon',
                  'srid': 4326,
                  'isEmpty': false,
                  'reason': 'Self-intersection',
                },
              ],
              'limitations': ['No legal boundary conclusion.'],
            },
            'reviewEvents': [
              {
                'id': 'event-1',
                'featureId': '142/3A',
                'decision': 'source_data_check',
                'reason': 'Compare the source plan.',
                'reviewerUserId': '6b8c18c0-7b9e-4c1b-8f14-9d67a4d8a8a1',
                'createdAt': '2026-12-05T02:00:00Z',
              },
            ],
          },
        };

      final repository = ApiSpatialValidationRepository(api);
      final detail = await repository.getReport(
        caseId: caseId,
        reportId: reportId,
      );

      expect(
        api.lastGetPath,
        'cases/$caseId/spatial-validation-reports/$reportId',
      );
      expect(detail.features.single.featureId, '142/3A');
      expect(detail.eventsFor('142/3A').single.decision, 'source_data_check');
      expect(detail.limitations, contains('No legal boundary conclusion.'));
    });

    test('posts review decision without altering source feature identifier', () async {
      final api = _FakeJsonApi();
      final repository = ApiSpatialValidationRepository(api);

      await repository.submitReview(
        caseId: caseId,
        reportId: reportId,
        featureId: '142/3A',
        decision: 'confirmed_issue',
        reason: '  Reviewed against the source plan.  ',
      );

      expect(
        api.lastPostPath,
        'cases/$caseId/spatial-validation-reports/$reportId/reviews',
      );
      expect(api.lastPostBody, {
        'featureId': '142/3A',
        'decision': 'confirmed_issue',
        'reason': 'Reviewed against the source plan.',
      });
    });

    test('rejects invalid identifiers and empty review reasons before API call', () async {
      final api = _FakeJsonApi();
      final repository = ApiSpatialValidationRepository(api);

      await expectLater(
        repository.getReports('not-a-uuid'),
        throwsArgumentError,
      );
      await expectLater(
        repository.submitReview(
          caseId: caseId,
          reportId: reportId,
          featureId: '142/3A',
          decision: 'confirmed_issue',
          reason: '   ',
        ),
        throwsArgumentError,
      );
      expect(api.lastGetPath, isNull);
      expect(api.lastPostPath, isNull);
    });
  });
}
