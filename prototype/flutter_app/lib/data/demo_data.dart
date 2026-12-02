class DemoDocument {
  const DemoDocument({
    required this.title,
    required this.subtitle,
    required this.kind,
    required this.iconCode,
    required this.status,
    required this.statusLabel,
    required this.pages,
  });

  final String title;
  final String subtitle;
  final String kind;
  final int iconCode;
  final EvidenceStatus status;
  final String statusLabel;
  final int pages;
}

enum EvidenceStatus { reviewed, needsReview, pending }

class DemoData {
  static const caseName = 'Greenfield residence';
  static const location = 'Sample Village, Tiruvallur District, Tamil Nadu';
  static const surveyNumber = '142/3B';
  static const pattaNumber = 'PT-2048-XX';
  static const extent = '1,200 sq. ft.';

  static const documents = <DemoDocument>[
    DemoDocument(
      title: 'Patta & Chitta',
      subtitle: 'Revenue record · Uploaded 02 Dec 2026',
      kind: 'REVENUE',
      iconCode: 0xe873,
      status: EvidenceStatus.reviewed,
      statusLabel: 'Reviewed',
      pages: 2,
    ),
    DemoDocument(
      title: 'FMB sketch',
      subtitle: 'Survey record · Uploaded 02 Dec 2026',
      kind: 'SURVEY',
      iconCode: 0xe55c,
      status: EvidenceStatus.needsReview,
      statusLabel: 'Check extent',
      pages: 1,
    ),
    DemoDocument(
      title: 'Registered sale deed',
      subtitle: 'Registration record · Uploaded 01 Dec 2026',
      kind: 'DEED',
      iconCode: 0xe873,
      status: EvidenceStatus.reviewed,
      statusLabel: 'Reviewed',
      pages: 8,
    ),
    DemoDocument(
      title: 'Encumbrance Certificate',
      subtitle: 'Registration search · Not uploaded',
      kind: 'OPTIONAL',
      iconCode: 0xe8b6,
      status: EvidenceStatus.pending,
      statusLabel: 'Add document',
      pages: 0,
    ),
  ];

  static const issues = [
    (
      title: 'Extent needs a closer look',
      detail: 'The deed and FMB show different extent descriptions. Confirm both refer to the same parcel and subdivision.',
      tag: 'REVIEW NEEDED',
      priority: 'medium',
    ),
    (
      title: 'EC search scope not available',
      detail: 'No Encumbrance Certificate has been added. Transaction history has not been assessed.',
      tag: 'MISSING EVIDENCE',
      priority: 'low',
    ),
  ];

  static const actions = [
    (
      title: 'Confirm the FMB extent',
      detail: 'Review the highlighted field on page 1.',
      owner: 'You',
      done: false,
    ),
    (
      title: 'Add an EC for the relevant period',
      detail: 'Choose the relevant SRO and search period.',
      owner: 'You',
      done: false,
    ),
    (
      title: 'Ask a surveyor if the difference remains',
      detail: 'A field-level boundary question needs qualified review.',
      owner: 'Professional review',
      done: false,
    ),
  ];
}
