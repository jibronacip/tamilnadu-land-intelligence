import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:tamilnadu_land_intelligence/core/network/json_api.dart';
import 'package:tamilnadu_land_intelligence/features/spatial_validation/data/api_spatial_validation_repository.dart';
import 'package:tamilnadu_land_intelligence/features/spatial_validation/domain/spatial_validation_report.dart';

class _FakeJsonApi implements JsonApi {
  Object? getResponse;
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
  Future<Object?> patchJson(String path, {required Object body}) async => null;

  @override
  Future<Object?> deleteJson(String path) async => null;
}

const caseId = 'a6e8c3e1-04e6-49e0-9c4d-1d55d1a4a911';
const reportId = 'a3d36e9c-7a7a-47b2-9b8e-c4e64d2b29a1';


Map<String, Object?> _importReport({
  bool includeGeometry = false,
  int invalidCount = 1,
}) {
  final feature = <String, Object?>{
    'featureId': '142/3A',
    'status': 'invalid',
    'geometryType': 'ST_Polygon',
    'srid': 4326,
    'isEmpty': false,
    'reason': 'Self-intersection',
    'reviewState': 'pending_review',
  };
  if (includeGeometry) {
    feature['geometry'] = {
      'type': 'Polygon',
      'coordinates': <Object?>[],
    };
  }
  return {
    'schemaVersion': '1.0.0',
    'reportType': 'spatial-geometry-validation',
    'generatedAt': '2026-12-05T01:00:00Z',
    'dataset': {
      'datasetId': 'synthetic-demo',
      'sourceType': 'synthetic',
      'sourceTitle': 'Synthetic fixture',
      'sourceAuthority': 'Project test fixture',
      'accessedAt': '2026-12-05T00:00:00Z',
      'sourceCrs': 'OGC:CRS84',
      'sourceSha256': List.filled(64, 'c').join(),
      'approvalReference': null,
    },
    'outcome': invalidCount > 0 ? 'review_required' : 'valid',
    'stage': 'topology',
    'counts': {
      'totalFeatures': 1,
      'valid': 1 - invalidCount,
      'invalid': invalidCount,
      'preflightIssues': 0,
    },
    'preflightIssues': <Object?>[],
    'features': [feature],
    'limitations': ['No legal boundary conclusion.'],
  };
}

void main() {
  group('SpatialValidationReportImport', () {
    test('parses a valid geometry-free report and preserves source checksum', () {
      final report = SpatialValidationReportImport.parseJson(
        jsonEncode(_importReport()),
      );

      expect(report.datasetId, 'synthetic-demo');
      expect(report.outcome, 'review_required');
      expect(report.invalidFeatures, 1);
      expect(report.sourceSha256, List.filled(64, 'c').join());
      expect(report.payload.containsKey('features'), isTrue);
    });

    test('rejects geometry fields before any API request', () {
      expect(
        () => SpatialValidationReportImport.parseJson(
          jsonEncode(_importReport(includeGeometry: true)),
        ),
        throwsA(isA<FormatException>()),
      );
    });

    test('rejects inconsistent report counts', () {
      final invalid = _importReport()..['counts'] = {
        'totalFeatures': 1,
        'valid': 1,
        'invalid': 0,
        'preflightIssues': 0,
      };
      expect(
        () => SpatialValidationReportImport.parseJson(jsonEncode(invalid)),
        throwsFormatException,
      );
    });
  });

  group('ApiSpatialValidationRepository', () {
    test('parses report list summaries and checksum-bound counts', () async {
      final api = _FakeJsonApi()
        ..getResponse = {
          'data': [
            {
              'id': reportId,
              'datasetId': 'synthetic-demo',
              'sourceSha256': List.filled(64, 'a').join(),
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
            'sourceSha256': List.filled(64, 'b').join(),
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

    test('registers a parsed report using the case-scoped endpoint', () async {
      final api = _FakeJsonApi();
      final repository = ApiSpatialValidationRepository(api);
      final report = SpatialValidationReportImport.parseJson(
        jsonEncode(_importReport()),
      );

      await repository.registerReport(caseId: caseId, report: report);

      expect(
        api.lastPostPath,
        'cases/$caseId/spatial-validation-reports',
      );
      expect(api.lastPostBody, report.payload);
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
