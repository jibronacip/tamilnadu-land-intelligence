import 'dart:convert';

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

class SpatialValidationReportImport {
  const SpatialValidationReportImport({
    required this.payload,
    required this.datasetId,
    required this.sourceSha256,
    required this.sourceTitle,
    required this.sourceAuthority,
    required this.outcome,
    required this.stage,
    required this.totalFeatures,
    required this.validFeatures,
    required this.invalidFeatures,
    required this.preflightIssueCount,
  });

  final Map<String, Object?> payload;
  final String datasetId;
  final String sourceSha256;
  final String? sourceTitle;
  final String? sourceAuthority;
  final String outcome;
  final String stage;
  final int totalFeatures;
  final int validFeatures;
  final int invalidFeatures;
  final int preflightIssueCount;

  static SpatialValidationReportImport parseJson(String source) {
    final decoded = jsonDecode(source);
    final report = _strictMap(decoded, 'report', {
      'schemaVersion',
      'reportType',
      'generatedAt',
      'dataset',
      'outcome',
      'stage',
      'counts',
      'preflightIssues',
      'features',
      'limitations',
    });
    if (report['reportType'] != 'spatial-geometry-validation') {
      throw const FormatException('This is not a spatial validation report.');
    }
    final version = report['schemaVersion'];
    if (version is! String || version.isEmpty || version.length > 20) {
      throw const FormatException('The report schema version is invalid.');
    }
    final generatedAt = report['generatedAt'];
    if (generatedAt is! String ||
        !RegExp(r'(Z|[+-][0-9]{2}:[0-9]{2})$').hasMatch(generatedAt) ||
        DateTime.tryParse(generatedAt) == null) {
      throw const FormatException('The report generation date is invalid.');
    }
    final dataset = _strictMap(report['dataset'], 'dataset', {
      'datasetId',
      'sourceType',
      'sourceTitle',
      'sourceAuthority',
      'accessedAt',
      'sourceCrs',
      'sourceSha256',
      'approvalReference',
    });
    final datasetId = dataset['datasetId'];
    final sourceSha256 = dataset['sourceSha256'];
    if (datasetId is! String ||
        !RegExp(r'^[a-z0-9][a-z0-9._-]{2,79}$').hasMatch(datasetId)) {
      throw const FormatException('The dataset identifier is invalid.');
    }
    if (sourceSha256 is! String ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(sourceSha256)) {
      throw const FormatException('The source SHA-256 checksum is invalid.');
    }
    for (final key in [
      'sourceType',
      'sourceTitle',
      'sourceAuthority',
      'accessedAt',
      'sourceCrs',
      'approvalReference',
    ]) {
      final value = dataset[key];
      if (value != null && value is! String) {
        throw FormatException('The dataset field $key is invalid.');
      }
    }
    final sourceTitle = dataset['sourceTitle'];
    final sourceAuthority = dataset['sourceAuthority'];
    if (sourceTitle is String && sourceTitle.length > 300) {
      throw const FormatException('The source title is too long.');
    }
    if (sourceAuthority is String && sourceAuthority.length > 300) {
      throw const FormatException('The source authority is too long.');
    }
    const datasetFieldLimits = {
      'sourceType': 40,
      'accessedAt': 80,
      'sourceCrs': 80,
      'approvalReference': 500,
    };
    for (final entry in datasetFieldLimits.entries) {
      final value = dataset[entry.key];
      if (value is String && value.length > entry.value) {
        throw FormatException('The dataset field ${entry.key} is too long.');
      }
    }
    if (dataset['sourceType'] != null &&
        !{'synthetic', 'official', 'licensed', 'user_provided'}
            .contains(dataset['sourceType'])) {
      throw const FormatException('The dataset source type is invalid.');
    }
    final counts = _strictMap(report['counts'], 'counts', {
      'totalFeatures',
      'valid',
      'invalid',
      'preflightIssues',
    });
    int count(String key, int maximum) {
      final value = counts[key];
      if (value is! int || value < 0 || value > maximum) {
        throw FormatException('The report count $key is invalid.');
      }
      return value;
    }
    final total = count('totalFeatures', 1000);
    final valid = count('valid', 1000);
    final invalid = count('invalid', 1000);
    final issueCount = count('preflightIssues', 100);
    final rawFeatures = report['features'];
    final rawIssues = report['preflightIssues'];
    final rawLimitations = report['limitations'];
    if (rawFeatures is! List ||
        rawFeatures.length > 1000 ||
        rawIssues is! List ||
        rawIssues.length > 100 ||
        rawLimitations is! List ||
        rawLimitations.length > 20) {
      throw const FormatException('The report contains too many findings.');
    }
    final seenIds = <String>{};
    var actualValid = 0;
    var actualInvalid = 0;
    for (final raw in rawFeatures) {
      final feature = _strictMap(raw, 'feature', {
        'featureId',
        'status',
        'geometryType',
        'srid',
        'isEmpty',
        'reason',
        'reviewState',
      });
      final id = feature['featureId'];
      final status = feature['status'];
      if (id is! String ||
          id.trim().isEmpty ||
          id.length > 160 ||
          !seenIds.add(id)) {
        throw const FormatException('A feature identifier is invalid or duplicated.');
      }
      if (status != 'valid' && status != 'invalid') {
        throw const FormatException('A feature validation status is invalid.');
      }
      if (feature['reviewState'] !=
          (status == 'invalid' ? 'pending_review' : 'not_required')) {
        throw const FormatException('A feature review state is inconsistent.');
      }
      final geometryType = feature['geometryType'];
      final srid = feature['srid'];
      final isEmpty = feature['isEmpty'];
      final reason = feature['reason'];
      if ((geometryType != null &&
              (geometryType is! String || geometryType.length > 40)) ||
          (srid != null && (srid is! int || srid < 1)) ||
          (isEmpty != null && isEmpty is! bool) ||
          (reason != null && (reason is! String || reason.length > 500))) {
        throw const FormatException('A feature validation field is invalid.');
      }
      if (status == 'valid') {
        actualValid++;
      } else {
        actualInvalid++;
      }
    }
    for (final raw in rawIssues) {
      final issue = _strictMap(raw, 'preflight issue', {
        'code',
        'path',
        'message',
      });
      for (final key in ['code', 'path', 'message']) {
        final value = issue[key];
        final maximum = key == 'code' ? 100 : key == 'path' ? 300 : 300;
        if (value is! String || value.length > maximum) {
          throw FormatException('A preflight issue field $key is invalid.');
        }
      }
    }
    if (rawLimitations.any((value) => value is! String || value.length > 500)) {
      throw const FormatException('A report limitation is invalid.');
    }
    if (total != rawFeatures.length ||
        valid != actualValid ||
        invalid != actualInvalid ||
        issueCount != rawIssues.length) {
      throw const FormatException('Report counts do not match its findings.');
    }
    final stage = report['stage'];
    final outcome = report['outcome'];
    if ((stage != 'preflight' && stage != 'topology') ||
        (outcome != 'blocked' &&
            outcome != 'review_required' &&
            outcome != 'valid') ||
        (stage == 'preflight' &&
            (outcome != 'blocked' || total != 0)) ||
        (stage == 'topology' &&
            outcome != (invalid > 0 ? 'review_required' : 'valid'))) {
      throw const FormatException('The report stage and outcome are inconsistent.');
    }
    return SpatialValidationReportImport(
      payload: report,
      datasetId: datasetId,
      sourceSha256: sourceSha256,
      sourceTitle: dataset['sourceTitle'] as String?,
      sourceAuthority: dataset['sourceAuthority'] as String?,
      outcome: outcome as String,
      stage: stage as String,
      totalFeatures: total,
      validFeatures: valid,
      invalidFeatures: invalid,
      preflightIssueCount: issueCount,
    );
  }
}

Map<String, Object?> _strictMap(
  Object? value,
  String field,
  Set<String> allowedKeys,
) {
  final map = _map(value, field);
  if (map.length != allowedKeys.length ||
      !map.keys.toSet().containsAll(allowedKeys)) {
    throw FormatException(
      'The $field contains unsupported fields. Geometry and extra data are not accepted.',
    );
  }
  return map;
}
).hasMatch(generatedAt) ||
        DateTime.tryParse(generatedAt) == null) {
      throw const FormatException('The report generation date is invalid.');
    }
    final dataset = _strictMap(report['dataset'], 'dataset', {
      'datasetId',
      'sourceType',
      'sourceTitle',
      'sourceAuthority',
      'accessedAt',
      'sourceCrs',
      'sourceSha256',
      'approvalReference',
    });
    final datasetId = dataset['datasetId'];
    final sourceSha256 = dataset['sourceSha256'];
    if (datasetId is! String ||
        datasetId.trim().length < 3 ||
        datasetId.length > 80) {
      throw const FormatException('The dataset identifier is invalid.');
    }
    if (sourceSha256 is! String ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(sourceSha256)) {
      throw const FormatException('The source SHA-256 checksum is invalid.');
    }
    for (final key in [
      'sourceType',
      'sourceTitle',
      'sourceAuthority',
      'accessedAt',
      'sourceCrs',
      'approvalReference',
    ]) {
      final value = dataset[key];
      if (value != null && value is! String) {
        throw FormatException('The dataset field $key is invalid.');
      }
    }
    if ((dataset['sourceTitle'] as String?)?.length case final length?
        when length > 300) {
      throw const FormatException('The source title is too long.');
    }
    if ((dataset['sourceAuthority'] as String?)?.length case final length?
        when length > 300) {
      throw const FormatException('The source authority is too long.');
    }
    final counts = _strictMap(report['counts'], 'counts', {
      'totalFeatures',
      'valid',
      'invalid',
      'preflightIssues',
    });
    int count(String key, int maximum) {
      final value = counts[key];
      if (value is! int || value < 0 || value > maximum) {
        throw FormatException('The report count $key is invalid.');
      }
      return value;
    }
    final total = count('totalFeatures', 1000);
    final valid = count('valid', 1000);
    final invalid = count('invalid', 1000);
    final issueCount = count('preflightIssues', 100);
    final rawFeatures = report['features'];
    final rawIssues = report['preflightIssues'];
    final rawLimitations = report['limitations'];
    if (rawFeatures is! List ||
        rawFeatures.length > 1000 ||
        rawIssues is! List ||
        rawIssues.length > 100 ||
        rawLimitations is! List ||
        rawLimitations.length > 20) {
      throw const FormatException('The report contains too many findings.');
    }
    final seenIds = <String>{};
    var actualValid = 0;
    var actualInvalid = 0;
    for (final raw in rawFeatures) {
      final feature = _strictMap(raw, 'feature', {
        'featureId',
        'status',
        'geometryType',
        'srid',
        'isEmpty',
        'reason',
        'reviewState',
      });
      final id = feature['featureId'];
      final status = feature['status'];
      if (id is! String ||
          id.trim().isEmpty ||
          id.length > 160 ||
          !seenIds.add(id)) {
        throw const FormatException('A feature identifier is invalid or duplicated.');
      }
      if (status != 'valid' && status != 'invalid') {
        throw const FormatException('A feature validation status is invalid.');
      }
      if (feature['reviewState'] !=
          (status == 'invalid' ? 'pending_review' : 'not_required')) {
        throw const FormatException('A feature review state is inconsistent.');
      }
      final geometryType = feature['geometryType'];
      final srid = feature['srid'];
      final isEmpty = feature['isEmpty'];
      final reason = feature['reason'];
      if ((geometryType != null &&
              (geometryType is! String || geometryType.length > 40)) ||
          (srid != null && (srid is! int || srid < 1)) ||
          (isEmpty != null && isEmpty is! bool) ||
          (reason != null && (reason is! String || reason.length > 500))) {
        throw const FormatException('A feature validation field is invalid.');
      }
      if (status == 'valid') {
        actualValid++;
      } else {
        actualInvalid++;
      }
    }
    for (final raw in rawIssues) {
      final issue = _strictMap(raw, 'preflight issue', {
        'code',
        'path',
        'message',
      });
      for (final key in ['code', 'path', 'message']) {
        final value = issue[key];
        final maximum = key == 'code' ? 100 : key == 'path' ? 300 : 300;
        if (value is! String || value.length > maximum) {
          throw FormatException('A preflight issue field $key is invalid.');
        }
      }
    }
    if (rawLimitations.any((value) => value is! String || value.length > 500)) {
      throw const FormatException('A report limitation is invalid.');
    }
    if (total != rawFeatures.length ||
        valid != actualValid ||
        invalid != actualInvalid ||
        issueCount != rawIssues.length) {
      throw const FormatException('Report counts do not match its findings.');
    }
    final stage = report['stage'];
    final outcome = report['outcome'];
    if ((stage != 'preflight' && stage != 'topology') ||
        (outcome != 'blocked' &&
            outcome != 'review_required' &&
            outcome != 'valid') ||
        (stage == 'preflight' &&
            (outcome != 'blocked' || total != 0)) ||
        (stage == 'topology' &&
            outcome != (invalid > 0 ? 'review_required' : 'valid'))) {
      throw const FormatException('The report stage and outcome are inconsistent.');
    }
    return SpatialValidationReportImport(
      payload: report,
      datasetId: datasetId,
      sourceSha256: sourceSha256,
      sourceTitle: dataset['sourceTitle'] as String?,
      sourceAuthority: dataset['sourceAuthority'] as String?,
      outcome: outcome as String,
      stage: stage as String,
      totalFeatures: total,
      validFeatures: valid,
      invalidFeatures: invalid,
      preflightIssueCount: issueCount,
    );
  }
}

Map<String, Object?> _strictMap(
  Object? value,
  String field,
  Set<String> allowedKeys,
) {
  final map = _map(value, field);
  if (map.keys.any((key) => !allowedKeys.contains(key))) {
    throw FormatException(
      'The $field contains unsupported fields. Geometry and extra data are not accepted.',
    );
  }
  return map;
}
).hasMatch(datasetId)) {
      throw const FormatException('The dataset identifier is invalid.');
    }
    if (sourceSha256 is! String ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(sourceSha256)) {
      throw const FormatException('The source SHA-256 checksum is invalid.');
    }
    for (final key in [
      'sourceType',
      'sourceTitle',
      'sourceAuthority',
      'accessedAt',
      'sourceCrs',
      'approvalReference',
    ]) {
      final value = dataset[key];
      if (value != null && value is! String) {
        throw FormatException('The dataset field $key is invalid.');
      }
    }
    if ((dataset['sourceTitle'] as String?)?.length case final length?
        when length > 300) {
      throw const FormatException('The source title is too long.');
    }
    if ((dataset['sourceAuthority'] as String?)?.length case final length?
        when length > 300) {
      throw const FormatException('The source authority is too long.');
    }
    final counts = _strictMap(report['counts'], 'counts', {
      'totalFeatures',
      'valid',
      'invalid',
      'preflightIssues',
    });
    int count(String key, int maximum) {
      final value = counts[key];
      if (value is! int || value < 0 || value > maximum) {
        throw FormatException('The report count $key is invalid.');
      }
      return value;
    }
    final total = count('totalFeatures', 1000);
    final valid = count('valid', 1000);
    final invalid = count('invalid', 1000);
    final issueCount = count('preflightIssues', 100);
    final rawFeatures = report['features'];
    final rawIssues = report['preflightIssues'];
    final rawLimitations = report['limitations'];
    if (rawFeatures is! List ||
        rawFeatures.length > 1000 ||
        rawIssues is! List ||
        rawIssues.length > 100 ||
        rawLimitations is! List ||
        rawLimitations.length > 20) {
      throw const FormatException('The report contains too many findings.');
    }
    final seenIds = <String>{};
    var actualValid = 0;
    var actualInvalid = 0;
    for (final raw in rawFeatures) {
      final feature = _strictMap(raw, 'feature', {
        'featureId',
        'status',
        'geometryType',
        'srid',
        'isEmpty',
        'reason',
        'reviewState',
      });
      final id = feature['featureId'];
      final status = feature['status'];
      if (id is! String ||
          id.trim().isEmpty ||
          id.length > 160 ||
          !seenIds.add(id)) {
        throw const FormatException('A feature identifier is invalid or duplicated.');
      }
      if (status != 'valid' && status != 'invalid') {
        throw const FormatException('A feature validation status is invalid.');
      }
      if (feature['reviewState'] !=
          (status == 'invalid' ? 'pending_review' : 'not_required')) {
        throw const FormatException('A feature review state is inconsistent.');
      }
      final geometryType = feature['geometryType'];
      final srid = feature['srid'];
      final isEmpty = feature['isEmpty'];
      final reason = feature['reason'];
      if ((geometryType != null &&
              (geometryType is! String || geometryType.length > 40)) ||
          (srid != null && (srid is! int || srid < 1)) ||
          (isEmpty != null && isEmpty is! bool) ||
          (reason != null && (reason is! String || reason.length > 500))) {
        throw const FormatException('A feature validation field is invalid.');
      }
      if (status == 'valid') {
        actualValid++;
      } else {
        actualInvalid++;
      }
    }
    for (final raw in rawIssues) {
      final issue = _strictMap(raw, 'preflight issue', {
        'code',
        'path',
        'message',
      });
      for (final key in ['code', 'path', 'message']) {
        final value = issue[key];
        final maximum = key == 'code' ? 100 : key == 'path' ? 300 : 300;
        if (value is! String || value.length > maximum) {
          throw FormatException('A preflight issue field $key is invalid.');
        }
      }
    }
    if (rawLimitations.any((value) => value is! String || value.length > 500)) {
      throw const FormatException('A report limitation is invalid.');
    }
    if (total != rawFeatures.length ||
        valid != actualValid ||
        invalid != actualInvalid ||
        issueCount != rawIssues.length) {
      throw const FormatException('Report counts do not match its findings.');
    }
    final stage = report['stage'];
    final outcome = report['outcome'];
    if ((stage != 'preflight' && stage != 'topology') ||
        (outcome != 'blocked' &&
            outcome != 'review_required' &&
            outcome != 'valid') ||
        (stage == 'preflight' &&
            (outcome != 'blocked' || total != 0)) ||
        (stage == 'topology' &&
            outcome != (invalid > 0 ? 'review_required' : 'valid'))) {
      throw const FormatException('The report stage and outcome are inconsistent.');
    }
    return SpatialValidationReportImport(
      payload: report,
      datasetId: datasetId,
      sourceSha256: sourceSha256,
      sourceTitle: dataset['sourceTitle'] as String?,
      sourceAuthority: dataset['sourceAuthority'] as String?,
      outcome: outcome as String,
      stage: stage as String,
      totalFeatures: total,
      validFeatures: valid,
      invalidFeatures: invalid,
      preflightIssueCount: issueCount,
    );
  }
}

Map<String, Object?> _strictMap(
  Object? value,
  String field,
  Set<String> allowedKeys,
) {
  final map = _map(value, field);
  if (map.keys.any((key) => !allowedKeys.contains(key))) {
    throw FormatException(
      'The $field contains unsupported fields. Geometry and extra data are not accepted.',
    );
  }
  return map;
}
).hasMatch(generatedAt) ||
        DateTime.tryParse(generatedAt) == null) {
      throw const FormatException('The report generation date is invalid.');
    }
    final dataset = _strictMap(report['dataset'], 'dataset', {
      'datasetId',
      'sourceType',
      'sourceTitle',
      'sourceAuthority',
      'accessedAt',
      'sourceCrs',
      'sourceSha256',
      'approvalReference',
    });
    final datasetId = dataset['datasetId'];
    final sourceSha256 = dataset['sourceSha256'];
    if (datasetId is! String ||
        datasetId.trim().length < 3 ||
        datasetId.length > 80) {
      throw const FormatException('The dataset identifier is invalid.');
    }
    if (sourceSha256 is! String ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(sourceSha256)) {
      throw const FormatException('The source SHA-256 checksum is invalid.');
    }
    for (final key in [
      'sourceType',
      'sourceTitle',
      'sourceAuthority',
      'accessedAt',
      'sourceCrs',
      'approvalReference',
    ]) {
      final value = dataset[key];
      if (value != null && value is! String) {
        throw FormatException('The dataset field $key is invalid.');
      }
    }
    if ((dataset['sourceTitle'] as String?)?.length case final length?
        when length > 300) {
      throw const FormatException('The source title is too long.');
    }
    if ((dataset['sourceAuthority'] as String?)?.length case final length?
        when length > 300) {
      throw const FormatException('The source authority is too long.');
    }
    final counts = _strictMap(report['counts'], 'counts', {
      'totalFeatures',
      'valid',
      'invalid',
      'preflightIssues',
    });
    int count(String key, int maximum) {
      final value = counts[key];
      if (value is! int || value < 0 || value > maximum) {
        throw FormatException('The report count $key is invalid.');
      }
      return value;
    }
    final total = count('totalFeatures', 1000);
    final valid = count('valid', 1000);
    final invalid = count('invalid', 1000);
    final issueCount = count('preflightIssues', 100);
    final rawFeatures = report['features'];
    final rawIssues = report['preflightIssues'];
    final rawLimitations = report['limitations'];
    if (rawFeatures is! List ||
        rawFeatures.length > 1000 ||
        rawIssues is! List ||
        rawIssues.length > 100 ||
        rawLimitations is! List ||
        rawLimitations.length > 20) {
      throw const FormatException('The report contains too many findings.');
    }
    final seenIds = <String>{};
    var actualValid = 0;
    var actualInvalid = 0;
    for (final raw in rawFeatures) {
      final feature = _strictMap(raw, 'feature', {
        'featureId',
        'status',
        'geometryType',
        'srid',
        'isEmpty',
        'reason',
        'reviewState',
      });
      final id = feature['featureId'];
      final status = feature['status'];
      if (id is! String ||
          id.trim().isEmpty ||
          id.length > 160 ||
          !seenIds.add(id)) {
        throw const FormatException('A feature identifier is invalid or duplicated.');
      }
      if (status != 'valid' && status != 'invalid') {
        throw const FormatException('A feature validation status is invalid.');
      }
      if (feature['reviewState'] !=
          (status == 'invalid' ? 'pending_review' : 'not_required')) {
        throw const FormatException('A feature review state is inconsistent.');
      }
      final geometryType = feature['geometryType'];
      final srid = feature['srid'];
      final isEmpty = feature['isEmpty'];
      final reason = feature['reason'];
      if ((geometryType != null &&
              (geometryType is! String || geometryType.length > 40)) ||
          (srid != null && (srid is! int || srid < 1)) ||
          (isEmpty != null && isEmpty is! bool) ||
          (reason != null && (reason is! String || reason.length > 500))) {
        throw const FormatException('A feature validation field is invalid.');
      }
      if (status == 'valid') {
        actualValid++;
      } else {
        actualInvalid++;
      }
    }
    for (final raw in rawIssues) {
      final issue = _strictMap(raw, 'preflight issue', {
        'code',
        'path',
        'message',
      });
      for (final key in ['code', 'path', 'message']) {
        final value = issue[key];
        final maximum = key == 'code' ? 100 : key == 'path' ? 300 : 300;
        if (value is! String || value.length > maximum) {
          throw FormatException('A preflight issue field $key is invalid.');
        }
      }
    }
    if (rawLimitations.any((value) => value is! String || value.length > 500)) {
      throw const FormatException('A report limitation is invalid.');
    }
    if (total != rawFeatures.length ||
        valid != actualValid ||
        invalid != actualInvalid ||
        issueCount != rawIssues.length) {
      throw const FormatException('Report counts do not match its findings.');
    }
    final stage = report['stage'];
    final outcome = report['outcome'];
    if ((stage != 'preflight' && stage != 'topology') ||
        (outcome != 'blocked' &&
            outcome != 'review_required' &&
            outcome != 'valid') ||
        (stage == 'preflight' &&
            (outcome != 'blocked' || total != 0)) ||
        (stage == 'topology' &&
            outcome != (invalid > 0 ? 'review_required' : 'valid'))) {
      throw const FormatException('The report stage and outcome are inconsistent.');
    }
    return SpatialValidationReportImport(
      payload: report,
      datasetId: datasetId,
      sourceSha256: sourceSha256,
      sourceTitle: dataset['sourceTitle'] as String?,
      sourceAuthority: dataset['sourceAuthority'] as String?,
      outcome: outcome as String,
      stage: stage as String,
      totalFeatures: total,
      validFeatures: valid,
      invalidFeatures: invalid,
      preflightIssueCount: issueCount,
    );
  }
}

Map<String, Object?> _strictMap(
  Object? value,
  String field,
  Set<String> allowedKeys,
) {
  final map = _map(value, field);
  if (map.keys.any((key) => !allowedKeys.contains(key))) {
    throw FormatException(
      'The $field contains unsupported fields. Geometry and extra data are not accepted.',
    );
  }
  return map;
}
