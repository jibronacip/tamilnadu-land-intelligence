import 'dart:ui';

abstract interface class LocaleRepository {
  Future<Locale?> loadLocale();
  Future<void> saveLocale(Locale? locale);
}
