import 'package:flutter_test/flutter_test.dart';
import 'package:tamilnadu_land_intelligence/core/network/json_api.dart';
import 'package:tamilnadu_land_intelligence/features/natham_investigation/data/api_natham_investigation_repository.dart';

class FakeJsonApi implements JsonApi {
  Object? getResponse;
  Object? postResponse;
  Object? patchResponse;
  String? lastGetPath;
  String? lastPostPath;
  String? lastPatchPath;
  Object? lastPostBody;
  Object? lastPatchBody;

  @override
  Future<Object?> getJson(String path) async {
    lastGetPath = path;
    return getResponse;
  }

  @override
  Future<Object?> postJson(String path, {required Object body}) async {
    lastPostPath = path;
    lastPostBody = body;
    return postResponse;
  }

  @override
  Future<Object?> patchJson(String path, {required Object body}) async {
    lastPatchPath = path;
    lastPatchBody = body;
    return patchResponse;
  }

  @override
  Future<Object?> deleteJson(String path) async => null;
}

const caseId = 'a6e8c3e1-04e6-49e0-9c4d-1d55d1a4a911';
const investigationId = 'd1e5a9c3-7b2f-4a6d-8c1e-5f9a3b7d2c6e';

Map<String, Object?> inputJson() => {
      'district': 'Villupuram',
      'taluk': 'Gingee',
      'village': 'Example Village',
      'localityType': 'village',
      'classificationEntries': [
        {
          'rawText': 'நத்தம் புறம்போக்கு',
          'documentType': 'natham_a_register',
          'recordYear': 1987,
          'columnOrRemark': 'Classification',
          'sourcePage': 2,
          'sourceState': 'original',
        }
      ],
      'identifiers': [
        {
          'source': 'natham_a_register',
          'system': 'natham_survey',
          'rawValue': '142/3A',
        }
      ],
      'recordsAvailable': ['natham_a_register'],
      'issue': 'record_access',
      'onlineRecordResult': 'no_result',
      'aRegisterHolder': 'unknown',
      'chittaHolder': 'unknown',
      'go221Cited': false,
      'go105AmendmentCited': false,
      'chennaiAreaApplicability': 'outside_chennai',
    };

Map<String, Object?> triageJson() => {
      'schemaVersion': 'natham-investigation-v1',
      'status': 'evidence_collection',
      'locator': {
        'district': 'Villupuram',
        'taluk': 'Gingee',
        'village': 'Example Village',
        'localityType': 'village',
        'missing': <Object?>[],
      },
      'issue': 'record_access',
      'onlineSearch': null,
      'classificationEntries': inputJson()['classificationEntries'],
      'nathamOrderScope': {
        'reportedAreaCategory': 'outside_chennai',
        'verified': false,
      },
      'classificationRuleApplication':
          'disabled_pending_authenticated_order_and_scope_verification',
      'findings': [
        {
          'code': 'ONLINE_SEARCH_NO_RESULT',
          'severity': 'information',
          'message': 'No online result does not establish record absence.',
        }
      ],
      'evidenceRequests': [
        {
          'code': 'CHECK_MANUAL_RECORD_CUSTODY',
          'records': ['original/current Natham A-Register'],
          'reason': 'Check the underlying manual record.',
        }
      ],
      'nextSteps': ['Request the certified source record.'],
      'authorityQuestions': ['Who maintains the original record?'],
      'holdPrivateTransactionOrOccupationAdvice': false,
      'safeguards': ['No title verdict is produced.'],
      'disclaimer': 'Evidence-routing aid only.',
    };

Map<String, Object?> summaryJson() => {
      'id': investigationId,
      'title': 'Natham investigation',
      'issue': 'record_access',
      'status': 'evidence_collection',
      'revision': 1,
      'createdAt': '2026-12-06T00:00:00.000Z',
      'updatedAt': '2026-12-06T00:00:00.000Z',
    };

Map<String, Object?> investigationJson({bool includeHistory = true}) => {
      ...summaryJson(),
      'input': inputJson(),
      'result': triageJson(),
      if (includeHistory)
        'history': [
          {
            'revision': 1,
            'createdAt': '2026-12-06T00:00:00.000Z',
          }
        ],
    };

void main() {
  test('previews triage while preserving original Tamil classification text', () async {
    final api = FakeJsonApi()..postResponse = {'data': triageJson()};
    final repository = ApiNathamInvestigationRepository(api);

    final result = await repository.preview(caseId: caseId, input: inputJson());

    expect(api.lastPostPath, 'cases/$caseId/natham-investigation/triage');
    expect(
      (api.lastPostBody as Map<String, Object?>)['classificationEntries'],
      inputJson()['classificationEntries'],
    );
    expect(result.status, 'evidence_collection');
    expect(result.findings.single['code'], 'ONLINE_SEARCH_NO_RESULT');
  });

  test('lists saved investigations as typed summaries', () async {
    final api = FakeJsonApi()..getResponse = {'data': [summaryJson()]};
    final repository = ApiNathamInvestigationRepository(api);

    final results = await repository.getInvestigations(caseId);

    expect(api.lastGetPath, 'cases/$caseId/natham-investigation');
    expect(results.single.id, investigationId);
    expect(results.single.revision, 1);
    expect(results.single.status, 'evidence_collection');
  });

  test('loads a saved investigation with input, result and revision history', () async {
    final api = FakeJsonApi()..getResponse = {'data': investigationJson()};
    final repository = ApiNathamInvestigationRepository(api);

    final result = await repository.getInvestigation(
      caseId: caseId,
      investigationId: investigationId,
    );

    expect(
      api.lastGetPath,
      'cases/$caseId/natham-investigation/$investigationId',
    );
    expect(result.input['district'], 'Villupuram');
    expect(result.result.schemaVersion, 'natham-investigation-v1');
    expect(result.history.single.revision, 1);
  });

  test('creates a saved investigation with a trimmed title and evidence snapshot', () async {
    final api = FakeJsonApi()..postResponse = {'data': investigationJson()};
    final repository = ApiNathamInvestigationRepository(api);

    final result = await repository.createInvestigation(
      caseId: caseId,
      title: '  Gingee Natham review  ',
      input: inputJson(),
    );

    expect(api.lastPostPath, 'cases/$caseId/natham-investigation');
    expect(api.lastPostBody, {
      'title': 'Gingee Natham review',
      'input': inputJson(),
    });
    expect(result.id, investigationId);
  });

  test('updates a saved investigation with optimistic version and PATCH', () async {
    final api = FakeJsonApi()
      ..patchResponse = {
        'data': {
          ...investigationJson(),
          'revision': 2,
          'history': null,
        }
      };
    final repository = ApiNathamInvestigationRepository(api);

    final result = await repository.updateInvestigation(
      caseId: caseId,
      investigationId: investigationId,
      expectedVersion: 1,
      title: 'Updated Natham review',
      input: inputJson(),
    );

    expect(
      api.lastPatchPath,
      'cases/$caseId/natham-investigation/$investigationId',
    );
    expect(api.lastPatchBody, {
      'expectedVersion': 1,
      'title': 'Updated Natham review',
      'input': inputJson(),
    });
    expect(result.revision, 2);
  });

  test('rejects invalid identifiers, titles and revision numbers before API calls', () async {
    final api = FakeJsonApi();
    final repository = ApiNathamInvestigationRepository(api);

    await expectLater(
      repository.getInvestigations('not-a-uuid'),
      throwsArgumentError,
    );
    await expectLater(
      repository.createInvestigation(
        caseId: caseId,
        title: '   ',
        input: inputJson(),
      ),
      throwsArgumentError,
    );
    await expectLater(
      repository.updateInvestigation(
        caseId: caseId,
        investigationId: investigationId,
        expectedVersion: 0,
        input: inputJson(),
      ),
      throwsArgumentError,
    );

    expect(api.lastGetPath, isNull);
    expect(api.lastPostPath, isNull);
    expect(api.lastPatchPath, isNull);
  });

  test('rejects malformed API envelopes and missing revision fields', () async {
    final api = FakeJsonApi()..getResponse = {'data': 'not-a-list'};
    final repository = ApiNathamInvestigationRepository(api);

    await expectLater(
      repository.getInvestigations(caseId),
      throwsFormatException,
    );

    api.getResponse = {'data': {...summaryJson(), 'revision': 'one'}};
    await expectLater(
      repository.getInvestigation(
        caseId: caseId,
        investigationId: investigationId,
      ),
      throwsFormatException,
    );
  });
}
