import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/locale_repository.dart';
import '../data/shared_preferences_locale_repository.dart';

final localeRepositoryProvider = Provider<LocaleRepository>(
  (ref) => SharedPreferencesLocaleRepository(SharedPreferencesAsync()),
);

final localeControllerProvider =
    NotifierProvider<LocaleController, Locale?>(LocaleController.new);

class LocaleController extends Notifier<Locale?> {
  @override
  Locale? build() => null;

  Future<void> loadSavedLocale() async {
    state = await ref.read(localeRepositoryProvider).loadLocale();
  }

  Future<void> setLocale(Locale? locale) async {
    if (locale != null &&
        locale.languageCode != 'en' &&
        locale.languageCode != 'ta') {
      throw ArgumentError.value(locale, 'locale', 'Unsupported language');
    }
    state = locale;
    await ref.read(localeRepositoryProvider).saveLocale(locale);
  }
}
