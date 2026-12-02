import 'dart:ui';

import 'package:shared_preferences/shared_preferences.dart';

import 'locale_repository.dart';

class SharedPreferencesLocaleRepository implements LocaleRepository {
  SharedPreferencesLocaleRepository(this._preferences);

  static const _localeKey = 'preferred_locale';
  final SharedPreferencesAsync _preferences;

  @override
  Future<Locale?> loadLocale() async {
    final languageCode = await _preferences.getString(_localeKey);
    if (languageCode == 'en' || languageCode == 'ta') {
      return Locale(languageCode!);
    }
    return null;
  }

  @override
  Future<void> saveLocale(Locale? locale) async {
    if (locale == null) {
      await _preferences.remove(_localeKey);
      return;
    }
    if (locale.languageCode != 'en' && locale.languageCode != 'ta') {
      throw ArgumentError.value(locale, 'locale', 'Unsupported language');
    }
    await _preferences.setString(_localeKey, locale.languageCode);
  }
}
