import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tamilnadu_land_intelligence/l10n/app_localizations.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('ta');
  });

  test('English messages load from the generated catalog', () async {
    final messages =
        await AppLocalizations.delegate.load(const Locale('en'));

    expect(messages.overview, 'Overview');
    expect(messages.documents, 'Documents');
    expect(messages.evidenceFirst, 'Evidence first.');
  });

  test('Tamil messages load from the generated catalog', () async {
    final messages =
        await AppLocalizations.delegate.load(const Locale('ta'));

    expect(messages.overview, 'கண்ணோட்டம்');
    expect(messages.documents, 'ஆவணங்கள்');
    expect(messages.evidenceFirst, 'ஆதாரங்களுக்கு முன்னுரிமை.');
  });

  test('extent and date messages accept typed values', () async {
    final english =
        await AppLocalizations.delegate.load(const Locale('en'));
    final tamil =
        await AppLocalizations.delegate.load(const Locale('ta'));

    expect(english.extentValue(1250.5), contains('1,250.5'));
    expect(
      english.recordDate(DateTime(2026, 12, 2)),
      contains('Dec'),
    );
    expect(tamil.extentValue(1250.5), contains('1,250.5'));
    expect(
      tamil.recordDate(DateTime(2026, 12, 2)),
      contains('டிச'),
    );
  });
}
