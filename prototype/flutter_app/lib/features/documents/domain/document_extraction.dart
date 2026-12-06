enum FieldReviewAction { confirmed, corrected, rejected, unreadable }

class DocumentExtractionBundle {
  const DocumentExtractionBundle({
    required this.runs,
    required this.pages,
    required this.fields,
  });

  final List<ExtractionRun> runs;
  final List<DocumentPageInfo> pages;
  final List<ExtractedDocumentField> fields;

  factory DocumentExtractionBundle.fromJson(Map<String, Object?> json) {
    final rawRuns = json['runs'];
    final rawPages = json['pages'];
    final rawFields = json['fields'];
    if (rawRuns is! List || rawPages is! List || rawFields is! List) {
      throw const FormatException('The extraction response is invalid.');
    }
    return DocumentExtractionBundle(
      runs: rawRuns
          .map((row) => ExtractionRun.fromJson(_asMap(row)))
          .toList(growable: false),
      pages: rawPages
          .map((row) => DocumentPageInfo.fromJson(_asMap(row)))
          .toList(growable: false),
      fields: rawFields
          .map((row) => ExtractedDocumentField.fromJson(_asMap(row)))
          .toList(growable: false),
    );
  }
}

class DocumentPageInfo {
  const DocumentPageInfo({
    required this.id,
    required this.pageNumber,
    required this.sourceWidth,
    required this.sourceHeight,
    required this.dimensionUnit,
    required this.intrinsicRotation,
    required this.processingStatus,
    this.hasThumbnail = false,
  });

  final String id;
  final int pageNumber;
  final double sourceWidth;
  final double sourceHeight;
  final String dimensionUnit;
  final int intrinsicRotation;
  final String processingStatus;
  final bool hasThumbnail;

  factory DocumentPageInfo.fromJson(Map<String, Object?> json) {
    final pageNumber = _requiredInt(json, 'pageNumber');
    final rotation = _requiredInt(json, 'intrinsicRotation');
    final dimensionUnit = _requiredString(json, 'dimensionUnit');
    final processingStatus = _requiredString(json, 'processingStatus');
    if (pageNumber < 1 ||
        ![0, 90, 180, 270].contains(rotation) ||
        !['pdf_point', 'pixel'].contains(dimensionUnit) ||
        ![
          'pending',
          'rendered',
          'failed',
          'deleted',
        ].contains(processingStatus)) {
      throw const FormatException('The document page metadata is invalid.');
    }
    return DocumentPageInfo(
      id: _requiredString(json, 'id'),
      pageNumber: pageNumber,
      sourceWidth: _requiredDouble(json, 'sourceWidth'),
      sourceHeight: _requiredDouble(json, 'sourceHeight'),
      dimensionUnit: dimensionUnit,
      intrinsicRotation: rotation,
      processingStatus: processingStatus,
      hasThumbnail: json['hasThumbnail'] == true,
    );
  }
}

class ExtractionRun {
  const ExtractionRun({
    required this.id,
    required this.engineName,
    required this.engineVersion,
    required this.languages,
    required this.status,
    required this.createdAt,
    this.startedAt,
    this.completedAt,
  });

  final String id;
  final String engineName;
  final String engineVersion;
  final List<String> languages;
  final String status;
  final DateTime createdAt;
  final DateTime? startedAt;
  final DateTime? completedAt;

  factory ExtractionRun.fromJson(Map<String, Object?> json) {
    final rawLanguages = json['languages'];
    if (rawLanguages is! List || rawLanguages.any((item) => item is! String)) {
      throw const FormatException('The extraction languages are invalid.');
    }
    return ExtractionRun(
      id: _requiredString(json, 'id'),
      engineName: _requiredString(json, 'engineName'),
      engineVersion: _requiredString(json, 'engineVersion'),
      languages: List.unmodifiable(rawLanguages.cast<String>()),
      status: _requiredString(json, 'status'),
      createdAt: _requiredDate(json, 'createdAt'),
      startedAt: _optionalDate(json, 'startedAt'),
      completedAt: _optionalDate(json, 'completedAt'),
    );
  }
}

class ExtractedDocumentField {
  const ExtractedDocumentField({
    required this.id,
    required this.extractionRunId,
    required this.documentPageId,
    required this.pageNumber,
    required this.sourceWidth,
    required this.sourceHeight,
    required this.dimensionUnit,
    required this.fieldKey,
    required this.rawText,
    required this.confidence,
    required this.engineName,
    required this.engineVersion,
    required this.coordinateFrameVersion,
    required this.reviewEvents,
    this.parsedValue,
    this.normalizedValue,
    this.languageCode,
    this.bboxLeft,
    this.bboxTop,
    this.bboxWidth,
    this.bboxHeight,
  });

  final String id;
  final String extractionRunId;
  final String documentPageId;
  final int pageNumber;
  final double sourceWidth;
  final double sourceHeight;
  final String dimensionUnit;
  final String fieldKey;
  final String rawText;
  final Object? parsedValue;
  final Object? normalizedValue;
  final String? languageCode;
  final double? confidence;
  final double? bboxLeft;
  final double? bboxTop;
  final double? bboxWidth;
  final double? bboxHeight;
  final String engineName;
  final String engineVersion;
  final String coordinateFrameVersion;
  final List<FieldReviewEvent> reviewEvents;

  factory ExtractedDocumentField.fromJson(Map<String, Object?> json) {
    final rawEvents = json['reviewEvents'];
    if (rawEvents is! List) {
      throw const FormatException('The field review history is invalid.');
    }
    return ExtractedDocumentField(
      id: _requiredString(json, 'id'),
      extractionRunId: _requiredString(json, 'extractionRunId'),
      documentPageId: _requiredString(json, 'documentPageId'),
      pageNumber: _requiredInt(json, 'pageNumber'),
      sourceWidth: _requiredDouble(json, 'sourceWidth'),
      sourceHeight: _requiredDouble(json, 'sourceHeight'),
      dimensionUnit: _requiredString(json, 'dimensionUnit'),
      fieldKey: _requiredString(json, 'fieldKey'),
      rawText: _requiredString(json, 'rawText'),
      parsedValue: json['parsedValue'],
      normalizedValue: json['normalizedValue'],
      languageCode: json['languageCode'] as String?,
      confidence: _optionalDouble(json, 'confidence'),
      bboxLeft: _optionalDouble(json, 'bboxLeft'),
      bboxTop: _optionalDouble(json, 'bboxTop'),
      bboxWidth: _optionalDouble(json, 'bboxWidth'),
      bboxHeight: _optionalDouble(json, 'bboxHeight'),
      engineName: _requiredString(json, 'engineName'),
      engineVersion: _requiredString(json, 'engineVersion'),
      coordinateFrameVersion: _requiredString(json, 'coordinateFrameVersion'),
      reviewEvents: rawEvents
          .map((event) => FieldReviewEvent.fromJson(_asMap(event)))
          .toList(growable: false),
    );
  }
}

class FieldReviewEvent {
  const FieldReviewEvent({
    required this.id,
    required this.action,
    required this.reviewerUserId,
    required this.createdAt,
    this.previousValue,
    this.submittedValue,
    this.reason,
    this.fieldKey = 'ocr_text',
  });

  final String id;
  final FieldReviewAction action;
  final String fieldKey;
  final Object? previousValue;
  final Object? submittedValue;
  final String? reason;
  final String reviewerUserId;
  final DateTime createdAt;

  factory FieldReviewEvent.fromJson(Map<String, Object?> json) {
    final actionName = _requiredString(json, 'action');
    final FieldReviewAction? action = switch (actionName) {
      'confirmed' => FieldReviewAction.confirmed,
      'corrected' => FieldReviewAction.corrected,
      'rejected' => FieldReviewAction.rejected,
      'unreadable' => FieldReviewAction.unreadable,
      _ => null,
    };
    if (action == null) {
      throw const FormatException('The field review action is invalid.');
    }
    return FieldReviewEvent(
      id: _requiredString(json, 'id'),
      action: action,
      previousValue: json['previousValue'],
      submittedValue: json['submittedValue'],
      reason: json['reason'] as String?,
      fieldKey: json['fieldKey'] is String
          ? json['fieldKey']! as String
          : 'ocr_text',
      reviewerUserId: _requiredString(json, 'reviewerUserId'),
      createdAt: _requiredDate(json, 'createdAt'),
    );
  }
}

Map<String, Object?> _asMap(Object? value) {
  if (value is Map<String, Object?>) return value;
  if (value is Map) return value.cast<String, Object?>();
  throw const FormatException(
    'The extraction response contains an invalid object.',
  );
}

String _requiredString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! String || value.isEmpty) {
    throw FormatException('The extraction response has no valid $key.');
  }
  return value;
}

int _requiredInt(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! int) {
    throw FormatException('The extraction response has no valid $key.');
  }
  return value;
}

double _requiredDouble(Map<String, Object?> json, String key) {
  final value = _parseDouble(json[key]);
  if (value == null || value <= 0) {
    throw FormatException('The extraction response has no valid $key.');
  }
  return value;
}

double? _optionalDouble(Map<String, Object?> json, String key) {
  final rawValue = json[key];
  if (rawValue == null) return null;
  final value = _parseDouble(rawValue);
  if (value == null) {
    throw FormatException('The extraction response has no valid $key.');
  }
  return value;
}

double? _parseDouble(Object? value) {
  final parsed = switch (value) {
    num number => number.toDouble(),
    String text => double.tryParse(text),
    _ => null,
  };
  return parsed != null && parsed.isFinite ? parsed : null;
}

DateTime _requiredDate(Map<String, Object?> json, String key) {
  final value = json[key];
  final parsed = value is String ? DateTime.tryParse(value) : null;
  if (parsed == null) {
    throw FormatException('The extraction response has no valid $key.');
  }
  return parsed;
}

DateTime? _optionalDate(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return null;
  final parsed = value is String ? DateTime.tryParse(value) : null;
  if (parsed == null) {
    throw FormatException('The extraction response has no valid $key.');
  }
  return parsed;
}
