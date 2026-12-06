import 'package:flutter_test/flutter_test.dart';
import 'package:tamilnadu_land_intelligence/core/network/json_api.dart';
import 'package:tamilnadu_land_intelligence/features/parcels/data/api_identifier_correlation_repository.dart';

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
const fromId = '5c7d9e21-5b82-4c33-9a2e-5b5b7b8c9d0e';
const toId = '6d8e0f32-6c93-4d44-ab3f-6c6c8c9d0e1f';
const correlationId = '7e9f1043-7da4-4e55-bc40-7d7d9dae1f20';

Map<String, Object?> correlationJson() => {
      'id': correlationId,
      'caseId': caseId,
      'fromIdentifierId': fromId,
      'toIdentifierId': toId,
      'relation': 'renumbered_to',
      'evidenceSummary': 'The approved subdivision record links both numbers.',
      'evidenceReference': 'Ref: Sample record 12/2024',
      'status': 'proposed',
      'createdAt': '2026-12-04T10:00:00.000Z',
      'fromSystem': 'survey_number',
      'fromRawValue': '142/3B',
      'toSystem': 'survey_number',
      'toRawValue': '142/3C',
      'reviewEvents': [
        {
          'id': '8fa01254-8eb5-4f66-8d51-8e8e0ebf2031',
          'previousStatus': 'proposed',
          'newStatus': 'needs_more_evidence',
          'reason': 'Attach the subdivision order.',
          'reviewerUserId': '9ab12365-9fc6-4077-9e62-9f9f1fc03142',
          'createdAt': '2026-12-04T11:00:00.000Z',
        }
      ],
    };

void main() {
  test('loads correlations and review history without losing raw identifiers', () async {
    final api = FakeJsonApi()..getResponse = {'data': [correlationJson()]};
    final repository = ApiIdentifierCorrelationRepository(api);

    final results = await repository.getCorrelations(caseId);

    expect(api.lastGetPath, 'cases/$caseId/identifier-correlations');
    expect(results.single.fromRawValue, '142/3B');
    expect(results.single.toRawValue, '142/3C');
    expect(results.single.reviewEvents.single.newStatus, 'needs_more_evidence');
  });

  test('proposes a correlation with evidence summary and optional source', () async {
    final api = FakeJsonApi()..postResponse = {'data': correlationJson()};
    final repository = ApiIdentifierCorrelationRepository(api);

    await repository.proposeCorrelation(
      caseId: caseId,
      fromIdentifierId: fromId,
      toIdentifierId: toId,
      relation: 'renumbered_to',
      evidenceSummary: '  The approved subdivision record links both numbers.  ',
      evidenceReference: ' Ref: Sample record 12/2024 ',
    );

    expect(api.lastPostPath, 'cases/$caseId/identifier-correlations');
    expect(api.lastBody, {
      'fromIdentifierId': fromId,
      'toIdentifierId': toId,
      'relation': 'renumbered_to',
      'evidenceSummary': 'The approved subdivision record links both numbers.',
      'evidenceReference': 'Ref: Sample record 12/2024',
    });
  });

  test('submits an explicit human review reason', () async {
    final api = FakeJsonApi();
    final repository = ApiIdentifierCorrelationRepository(api);

    await repository.reviewCorrelation(
      caseId: caseId,
      correlationId: correlationId,
      status: 'accepted',
      reason: '  Verified against the signed subdivision order.  ',
    );

    expect(
      api.lastPostPath,
      'cases/$caseId/identifier-correlations/$correlationId/reviews',
    );
    expect(api.lastBody, {
      'status': 'accepted',
      'reason': 'Verified against the signed subdivision order.',
    });
  });

  test('rejects self-correlation and unknown relation before API call', () async {
    final api = FakeJsonApi();
    final repository = ApiIdentifierCorrelationRepository(api);

    await expectLater(
      repository.proposeCorrelation(
        caseId: caseId,
        fromIdentifierId: fromId,
        toIdentifierId: fromId,
        relation: 'same_as',
        evidenceSummary: 'Duplicate identifier check.',
      ),
      throwsArgumentError,
    );
    await expectLater(
      repository.proposeCorrelation(
        caseId: caseId,
        fromIdentifierId: fromId,
        toIdentifierId: toId,
        relation: 'invented_relation',
        evidenceSummary: 'Some evidence.',
      ),
      throwsArgumentError,
    );
    expect(api.lastPostPath, isNull);
  });

  test('rejects invalid review status and empty reason before API call', () async {
    final api = FakeJsonApi();
    final repository = ApiIdentifierCorrelationRepository(api);

    await expectLater(
      repository.reviewCorrelation(
        caseId: caseId,
        correlationId: correlationId,
        status: 'auto_approved',
        reason: 'Reviewed.',
      ),
      throwsArgumentError,
    );
    await expectLater(
      repository.reviewCorrelation(
        caseId: caseId,
        correlationId: correlationId,
        status: 'rejected',
        reason: '  ',
      ),
      throwsArgumentError,
    );
    expect(api.lastPostPath, isNull);
  });
}
