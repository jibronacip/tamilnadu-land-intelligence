enum OfficialSourceCategory { landRecords, citizenServices, law, guidance }

String _requiredString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('Official source field $key is missing.');
  }
  return value;
}

int _requiredInt(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is int) return value;
  throw FormatException('Official source field $key is invalid.');
}

DateTime _requiredDate(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is String) {
    final parsed = DateTime.tryParse(value);
    if (parsed != null) return parsed;
  }
  throw FormatException('Official source field $key is invalid.');
}

DateTime? _optionalDate(Object? value) {
  if (value == null) return null;
  if (value is String) return DateTime.tryParse(value);
  throw const FormatException('Official source date is invalid.');
}

class OfficialSource {
  const OfficialSource({
    required this.id,
    required this.titleEn,
    required this.titleTa,
    required this.authorityEn,
    required this.authorityTa,
    required this.summaryEn,
    required this.summaryTa,
    required this.cautionEn,
    required this.cautionTa,
    required this.url,
    required this.category,
    required this.checkedOn,
    this.publicationDate,
    this.searchTerms = const [],
    this.versionNumber = 1,
    this.sourceType = 'official_portal',
    this.jurisdiction = 'Tamil Nadu, India',
    this.contentStatus = 'metadata_only',
    this.contentSha256,
  });
  final String id, titleEn, titleTa, authorityEn, authorityTa;
  final String summaryEn, summaryTa, cautionEn, cautionTa, url;
  final OfficialSourceCategory category;
  final DateTime checkedOn;
  final DateTime? publicationDate;
  final List<String> searchTerms;
  final int versionNumber;
  final String sourceType;
  final String jurisdiction;
  final String contentStatus;
  final String? contentSha256;

  factory OfficialSource.fromJson(Map<String, Object?> json) {
    final category = switch (json['category']) {
      'land_records' => OfficialSourceCategory.landRecords,
      'citizen_services' => OfficialSourceCategory.citizenServices,
      'law' => OfficialSourceCategory.law,
      'guidance' => OfficialSourceCategory.guidance,
      _ => throw const FormatException('Unknown official source category.'),
    };
    final terms = json['searchTerms'];
    return OfficialSource(
      id: _requiredString(json, 'id'),
      titleEn: _requiredString(json, 'titleEn'),
      titleTa: _requiredString(json, 'titleTa'),
      authorityEn: _requiredString(json, 'authorityEn'),
      authorityTa: _requiredString(json, 'authorityTa'),
      summaryEn: _requiredString(json, 'summaryEn'),
      summaryTa: _requiredString(json, 'summaryTa'),
      cautionEn: _requiredString(json, 'cautionEn'),
      cautionTa: _requiredString(json, 'cautionTa'),
      url: _requiredString(json, 'canonicalUrl'),
      category: category,
      checkedOn: _requiredDate(json, 'checkedAt'),
      publicationDate: _optionalDate(json['publicationDate']),
      searchTerms: terms is List
          ? terms.whereType<String>().toList(growable: false)
          : const [],
      versionNumber: _requiredInt(json, 'versionNumber'),
      sourceType: _requiredString(json, 'sourceType'),
      jurisdiction: _requiredString(json, 'jurisdiction'),
      contentStatus: _requiredString(json, 'contentStatus'),
      contentSha256: json['contentSha256'] is String
          ? json['contentSha256']! as String
          : null,
    );
  }

  String titleFor(bool tamil) => tamil ? titleTa : titleEn;
  String authorityFor(bool tamil) => tamil ? authorityTa : authorityEn;
  String summaryFor(bool tamil) => tamil ? summaryTa : summaryEn;
  String cautionFor(bool tamil) => tamil ? cautionTa : cautionEn;
}

final officialSources = <OfficialSource>[
  OfficialSource(
    id: 'tn-land-eservices',
    titleEn: 'Tamil Nadu land e-Services',
    titleTa: 'தமிழ்நாடு நிலம் மின் சேவைகள்',
    authorityEn: 'Government of Tamil Nadu · e-Governance',
    authorityTa: 'தமிழ்நாடு அரசு · மின் ஆளுமை',
    summaryEn:
        'Official entry point for Patta, Chitta, A-Register, FMB, TSLR and record verification services.',
    summaryTa:
        'பட்டா, சிட்டா, A-Register, FMB, TSLR மற்றும் பதிவுச் சரிபார்ப்பு சேவைகளுக்கான அதிகாரப்பூர்வ தளம்.',
    cautionEn:
        'Check the parcel, land category, record date and issuing authority on the live service. A portal result is not a title certificate.',
    cautionTa:
        'நேரடி சேவையில் நிலம், வகை, பதிவு தேதி மற்றும் வழங்கிய அதிகாரியைச் சரிபார்க்கவும். இணையதளப் பதிவு உரிமைச் சான்றிதழ் அல்ல.',
    url: 'https://eservices.tn.gov.in/eservicesnew/',
    category: OfficialSourceCategory.landRecords,
    checkedOn: DateTime(2026, 12, 6),
    searchTerms: [
      'patta',
      'chitta',
      'a-register',
      'fmb',
      'tslr',
      'poramboke',
      'பட்டா',
      'சிட்டா',
    ],
  ),
  OfficialSource(
    id: 'tamilnilam-citizen',
    titleEn: 'Tamil Nilam citizen portal',
    titleTa: 'தமிழ்நிலம் குடிமக்கள் தளம்',
    authorityEn: 'Government of Tamil Nadu · Revenue Department',
    authorityTa: 'தமிழ்நாடு அரசு · வருவாய்த் துறை',
    summaryEn:
        'Citizen-facing land record and Patta Transfer History services.',
    summaryTa:
        'குடிமக்களுக்கான நிலப் பதிவு மற்றும் பட்டா மாற்ற வரலாறு சேவைகள்.',
    cautionEn:
        'The 4 March 2026 announcement describes online private-land transfers from 2016 onwards. Do not assume every parcel or older transaction is covered.',
    cautionTa:
        '4 மார்ச் 2026 அறிவிப்பு 2016 முதல் ஆன்லைன் தனியார் நிலப் பட்டா மாற்றங்களை குறிப்பிடுகிறது. எல்லா நிலங்களும் பழைய பரிவர்த்தனைகளும் உள்ளடங்கும் எனக் கருத வேண்டாம்.',
    url: 'https://tamilnilam.tn.gov.in/citizen',
    category: OfficialSourceCategory.landRecords,
    checkedOn: DateTime(2026, 12, 6),
    publicationDate: DateTime(2026, 3, 4),
    searchTerms: [
      'patta transfer',
      'history',
      'mutation',
      'தமிழ்நிலம்',
      'பட்டா மாற்றம்',
    ],
  ),
  OfficialSource(
    id: 'esevai-service-list',
    titleEn: 'e-Sevai land service catalogue',
    titleTa: 'இ-சேவை நிலச் சேவை பட்டியல்',
    authorityEn: 'Tamil Nadu e-Governance Agency',
    authorityTa: 'தமிழ்நாடு மின் ஆளுமை முகமை',
    summaryEn:
        'Lists REV-501 full-field Patta transfer, REV-502 joint Patta transfer, REV-503 subdivision, REV-702 A-Register extract and REV-703 Chitta extract.',
    summaryTa:
        'REV-501 முழுப் புல பட்டா மாற்றம், REV-502 கூட்டு பட்டா மாற்றம், REV-503 உட்பிரிவு, REV-702 A-Register மற்றும் REV-703 சிட்டா சுருக்கங்களை பட்டியலிடுகிறது.',
    cautionEn:
        'Catalogue entries do not confirm eligibility, current fees, required documents or processing time. Recheck the live service before applying.',
    cautionTa:
        'சேவைப் பட்டியல் தகுதி, தற்போதைய கட்டணம், தேவையான ஆவணங்கள் அல்லது காலக்கெடுவை உறுதி செய்யாது. விண்ணப்பிக்கும் முன் நேரடி சேவையை மீண்டும் சரிபார்க்கவும்.',
    url: 'https://tnesevai.tn.gov.in/citizen/EsevaiServiceList.html',
    category: OfficialSourceCategory.citizenServices,
    checkedOn: DateTime(2026, 12, 6),
    searchTerms: [
      'rev-501',
      'rev-502',
      'rev-503',
      'rev-702',
      'rev-703',
      'application',
      'fee',
      'இ-சேவை',
    ],
  ),
  OfficialSource(
    id: 'cla-patta-transfer',
    titleEn: 'Commissionerate of Land Administration · Patta transfer',
    titleTa: 'நில நிர்வாக ஆணையரகம் · பட்டா மாற்றம்',
    authorityEn: 'Commissionerate of Land Administration, Tamil Nadu',
    authorityTa: 'தமிழ்நாடு நில நிர்வாக ஆணையரகம்',
    summaryEn:
        'Department guidance about Patta transfer and related revenue administration.',
    summaryTa:
        'பட்டா மாற்றம் மற்றும் தொடர்புடைய வருவாய் நிர்வாகம் குறித்த துறை வழிகாட்டுதல்.',
    cautionEn:
        'The page refers to older Government Orders and later changes. Do not rely on its historical timelines or appeal ladder without checking current orders and delegated powers.',
    cautionTa:
        'இந்தப் பக்கம் பழைய அரசாணைகளையும் பின்னர் செய்யப்பட்ட மாற்றங்களையும் குறிப்பிடுகிறது. தற்போதைய அரசாணைகள் மற்றும் அதிகாரப் பகிர்வைச் சரிபார்க்காமல் பழைய காலக்கெடு அல்லது மேல்முறையீட்டு முறையைப் பின்பற்ற வேண்டாம்.',
    url: 'https://cla.tn.gov.in/patta_transfer.html',
    category: OfficialSourceCategory.guidance,
    checkedOn: DateTime(2026, 12, 6),
    searchTerms: [
      'patta transfer',
      'appeal',
      'revision',
      'tahsildar',
      'பட்டா மாற்றம்',
      'மேல்முறையீடு',
    ],
  ),
  OfficialSource(
    id: 'patta-passbook-act',
    titleEn: 'Tamil Nadu Patta Pass Book Act, 1983',
    titleTa: 'தமிழ்நாடு பட்டா புத்தகச் சட்டம், 1983',
    authorityEn: 'India Code · Government of India',
    authorityTa: 'இந்தியா கோடு · இந்திய அரசு',
    summaryEn:
        'Official Act record and scanned statutory text for the Tamil Nadu Patta Pass Book Act.',
    summaryTa:
        'தமிழ்நாடு பட்டா புத்தகச் சட்டத்தின் அதிகாரப்பூர்வ பதிவு மற்றும் சட்ட உரையின் ஸ்கேன்.',
    cautionEn:
        'Read the official scan and check amendments, rules and current commencement before relying on a provision. OCR text is not a substitute for the scan.',
    cautionTa:
        'ஒரு பிரிவை நம்புவதற்கு முன் அதிகாரப்பூர்வ ஸ்கேன், திருத்தங்கள், விதிகள் மற்றும் அமலாக்க நிலையைச் சரிபார்க்கவும். OCR உரை ஸ்கேனுக்கு மாற்றாகாது.',
    url: 'https://www.indiacode.nic.in/handle/123456789/16934',
    category: OfficialSourceCategory.law,
    checkedOn: DateTime(2026, 12, 6),
    searchTerms: [
      'act',
      'statute',
      'section',
      'patta pass book',
      'சட்டம்',
      'பிரிவு',
    ],
  ),
  OfficialSource(
    id: 'ilr-launch',
    titleEn: 'Integrated Land Record service announcement',
    titleTa: 'ஒருங்கிணைந்த நிலப் பதிவு சேவை அறிவிப்பு',
    authorityEn: 'National Informatics Centre · Tamil Nadu',
    authorityTa: 'தேசிய தகவலியல் மையம் · தமிழ்நாடு',
    summaryEn:
        'The 4 March 2026 announcement describes ILR as combining textual Record of Rights, FMB/maps and Chitta.',
    summaryTa:
        '4 மார்ச் 2026 அறிவிப்பு, உரிமைப் பதிவு உரை, FMB/வரைபடங்கள் மற்றும் சிட்டா ஆகியவற்றை ILR ஒருங்கிணைப்பதாகக் குறிப்பிடுகிறது.',
    cautionEn:
        'This is a launch announcement, not proof that a particular parcel is covered or that every component is current. Inspect the live record and its date.',
    cautionTa:
        'இது சேவை தொடக்க அறிவிப்பு மட்டுமே. குறிப்பிட்ட நிலம் உள்ளடங்குகிறது அல்லது எல்லா பகுதிகளும் புதுப்பிக்கப்பட்டுள்ளன என்பதற்கான சான்றல்ல. நேரடி பதிவையும் அதன் தேதியையும் பார்க்கவும்.',
    url:
        'https://tn.nic.in/event/additional-land-records-services-launch-by-honourable-minister-for-revenue-and-disaster-management-tamil-nadu/',
    category: OfficialSourceCategory.guidance,
    checkedOn: DateTime(2026, 12, 6),
    publicationDate: DateTime(2026, 3, 4),
    searchTerms: [
      'integrated land record',
      'ilr',
      'fmb',
      'chitta',
      'record of rights',
      'ஒருங்கிணைந்த நிலப் பதிவு',
    ],
  ),
];
