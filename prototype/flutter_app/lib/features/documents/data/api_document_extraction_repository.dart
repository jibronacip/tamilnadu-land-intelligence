import '../../../core/network/json_api.dart';
import '../domain/document_extraction.dart';

abstract interface class DocumentExtractionRepository {
  Future<DocumentExtractionBundle> getExtractions({
    required String caseId,
    required String documentVersionId,
  });

  Future<FieldReviewEvent> submitReview({
    required String caseId,
    required String documentVersionId,
    required String extractionRunId,
    required String fieldId,
    required FieldReviewAction action,
    Object? submittedValue,
    String? reason,
    String fieldKey = 'ocr_text',
  });
}

class ApiDocumentExtractionRepository implements DocumentExtractionRepository {
  const ApiDocumentExtractionRepository(this._api);

  final JsonApi _api;

  @override
  Future<DocumentExtractionBundle> getExtractions({
    required String caseId,
    required String documentVersionId,
  }) async {
    final path = _documentPath(caseId, documentVersionId);
    final envelope = _asMap(await _api.getJson('$path/extractions'));
    return DocumentExtractionBundle.fromJson(_asMap(envelope['data']));
  }

  @override
  Future<FieldReviewEvent> submitReview({
    required String caseId,
    required String documentVersionId,
    required String extractionRunId,
    required String fieldId,
    required FieldReviewAction action,
    Object? submittedValue,
    String? reason,
    String fieldKey = 'ocr_text',
  }) async {
    if (!const {
      'ocr_text',
      'owner_name',
      'survey_number',
      'subdivision_number',
      'extent',
      'document_date',
      'registration_number',
      'village',
      'taluk',
      'district',
      'patta_number',
      'tslr_number',
    }.contains(fieldKey)) {
      throw ArgumentError.value(
        fieldKey,
        'fieldKey',
        'Unsupported field classification.',
      );
    }
    final body = <String, Object?>{'action': action.name, 'fieldKey': fieldKey};
    if (action == FieldReviewAction.corrected) {
      if (submittedValue == null) {
        throw ArgumentError.value(
          submittedValue,
          'submittedValue',
          'A correction requires a replacement value.',
        );
      }
      body['submittedValue'] = submittedValue;
    }
    if (reason != null && reason.trim().isNotEmpty) {
      body['reason'] = reason.trim();
    }
    final path =
        '${_documentPath(caseId, documentVersionId)}/extractions/'
        '${Uri.encodeComponent(extractionRunId)}/fields/'
        '${Uri.encodeComponent(fieldId)}/reviews';
    final envelope = _asMap(await _api.postJson(path, body: body));
    return FieldReviewEvent.fromJson(_asMap(envelope['data']));
  }

  String _documentPath(String caseId, String documentVersionId) {
    if (caseId.isEmpty || documentVersionId.isEmpty) {
      throw ArgumentError('A case ID and document version ID are required.');
    }
    return 'cases/${Uri.encodeComponent(caseId)}/documents/'
        '${Uri.encodeComponent(documentVersionId)}';
  }
}

Map<String, Object?> _asMap(Object? value) {
  if (value is Map<String, Object?>) return value;
  if (value is Map) return value.cast<String, Object?>();
  throw const FormatException('The API returned an invalid extraction object.');
}
