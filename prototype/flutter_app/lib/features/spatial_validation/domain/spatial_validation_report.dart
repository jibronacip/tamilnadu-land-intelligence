class SpatialValidationReportSummary {
  const SpatialValidationReportSummary({
    required this.id,
    required this.datasetId,
    required this.sourceSha256,
    required this.outcome,
    required this.stage,
    required this.createdAt,
    required this.totalFeatures,
    required this.validFeatures,
    required this.invalidFeatures,
  });

  final String id;
  final String datasetId;
  final String sourceSha256;
  final String outcome;
  final String stage;
  final DateTime createdAt;
  final int totalFeatures;
  final int validFeatures;
  final int invalidFeatures;

  factory SpatialValidationReportSummary.fromJson(Map<String, Object?> json) {
    final counts = _map(json['counts'], 'counts');
    return SpatialValidationReportSummary(
      id: _string(json, 'id'),
      datasetId: _string(json, 'datasetId'),
      sourceSha256: _string(json, 'sourceSha256'),
      outcome: _string(json, 'outcome'),
      stage: _string(json, 'stage'),
      createdAt: _date(json, 'createdAt'),
      totalFeatures: _integer(counts, 'totalFeatures'),
      validFeatures: _integer(counts, 'valid'),
      invalidFeatures: _integer(counts, 'invalid'),
    );
  }
}

class SpatialValidationFeature {
  const SpatialValidationFeature({
    required this.featureId,
    required this.status,
    required this.reviewState,
    this.geometryType,
    this.srid,
    this.isEmpty,
    this.reason,
  });

  final String featureId;
  final String status;
  final String reviewState;
  final String? geometryType;
  final int? srid;
  final bool? isEmpty;
  final String? reason;

  factory SpatialValidationFeature.fromJson(Map<String, Object?> json) {
    final srid = json['srid'];
    final isEmpty = json['isEmpty'];
    if (srid != null && srid is! int) {
      throw const FormatException('The spatial feature SRID is invalid.');
    }
    if (isEmpty != null && isEmpty is! bool) {
      throw const FormatException('The spatial feature empty flag is invalid.');
    }
    return SpatialValidationFeature(
      featureId: _string(json, 'featureId'),
      status: _string(json, 'status'),
      reviewState: _string(json, 'reviewState'),
      geometryType: json['geometryType'] as String?,
      srid: srid as int?,
      isEmpty: isEmpty as bool?,
      reason: json['reason'] as String?,
    );
  }
}

class SpatialValidationReviewEvent {
  const SpatialValidationReviewEvent({
    required this.id,
    required this.featureId,
    required this.decision,
    required this.reason,
    required this.createdAt,
    this.reviewerUserId,
  });

  final String id;
  final String featureId;
  final String decision;
  final String reason;
  final DateTime createdAt;
  final String? reviewerUserId;

  factory SpatialValidationReviewEvent.fromJson(Map<String, Object?> json) {
    return SpatialValidationReviewEvent(
      id: _string(json, 'id'),
      featureId: _string(json, 'featureId'),
      decision: _string(json, 'decision'),
      reason: _string(json, 'reason'),
      createdAt: _date(json, 'createdAt'),
      reviewerUserId: json['reviewerUserId'] as String?,
    );
  }
}

class SpatialValidationReportDetail {
  const SpatialValidationReportDetail({
    required this.summary,
    required this.features,
    required this.reviewEvents,
    required this.limitations,
  });

  final SpatialValidationReportSummary summary;
  final List<SpatialValidationFeature> features;
  final List<SpatialValidationReviewEvent> reviewEvents;
  final List<String> limitations;

  factory SpatialValidationReportDetail.fromJson(Map<String, Object?> json) {
    final report = _map(json['report'], 'report');
    final counts = _map(report['counts'], 'report.counts');
    final dataset = _map(report['dataset'], 'report.dataset');
    final features = _list(report['features'], 'report.features')
        .map((item) => SpatialValidationFeature.fromJson(_map(item, 'feature')))
        .toList(growable: false);
    final reviewEvents = _list(json['reviewEvents'], 'reviewEvents')
        .map((item) => SpatialValidationReviewEvent.fromJson(_map(item, 'review event')))
        .toList(growable: false);
    final limitations = _list(report['limitations'], 'limitations')
        .map((item) {
          if (item is! String) {
            throw const FormatException('A spatial report limitation is invalid.');
          }
          return item;
        }).toList(growable: false);

    return SpatialValidationReportDetail(
      summary: SpatialValidationReportSummary(
        id: _string(json, 'id'),
        datasetId: _string(json, 'datasetId'),
        sourceSha256: _string(json, 'sourceSha256'),
        outcome: _string(json, 'outcome'),
        stage: _string(json, 'stage'),
        createdAt: _date(json, 'createdAt'),
        totalFeatures: _integer(counts, 'totalFeatures'),
        validFeatures: _integer(counts, 'valid'),
        invalidFeatures: _integer(counts, 'invalid'),
      ),
      features: features,
      reviewEvents: reviewEvents,
      limitations: limitations,
    );
  }

  List<SpatialValidationReviewEvent> eventsFor(String featureId) =>
      reviewEvents.where((event) => event.featureId == featureId).toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
}

Map<String, Object?> _map(Object? value, String field) {
  if (value is Map<String, Object?>) return value;
  if (value is Map) return value.cast<String, Object?>();
  throw FormatException('The API spatial $field object is invalid.');
}

List<Object?> _list(Object? value, String field) {
  if (value is List) return value.cast<Object?>();
  throw FormatException('The API spatial $field list is invalid.');
}

String _string(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('The API spatial response has no valid $key.');
  }
  return value;
}

int _integer(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! int || value < 0) {
    throw FormatException('The API spatial response has no valid $key count.');
  }
  return value;
}

DateTime _date(Map<String, Object?> json, String key) {
  final value = json[key];
  final parsed = value is String ? DateTime.tryParse(value) : null;
  if (parsed == null) {
    throw FormatException('The API spatial response has no valid $key date.');
  }
  return parsed;
}
