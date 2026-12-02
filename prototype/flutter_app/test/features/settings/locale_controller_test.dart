import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tamilnadu_land_intelligence/features/settings/data/locale_repository.dart';
import 'package:tamilnadu_land_intelligence/features/settings/presentation/locale_providers.dart';

class FakeLocaleRepository implements LocaleRepository {
  FakeLocaleRepository(this.savedLocale);

  Locale? savedLocale;

  @override
  Future<Locale?> loadLocale() async => savedLocale;

  @override
  Future<void> saveLocale(Locale? locale) async {
    savedLocale = locale;
  }
}

void main() {
  test('loads saved Tamil locale', () async {
    final repository = FakeLocaleRepository(const Locale('ta'));
    final container = ProviderContainer(
      overrides: [localeRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);

    await container.read(localeControllerProvider.notifier).loadSavedLocale();

    expect(container.read(localeControllerProvider), const Locale('ta'));
  });

  test('persists selected English locale', () async {
    final repository = FakeLocaleRepository(null);
    final container = ProviderContainer(
      overrides: [localeRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);

    await container
        .read(localeControllerProvider.notifier)
        .setLocale(const Locale('en'));

    expect(container.read(localeControllerProvider), const Locale('en'));
    expect(repository.savedLocale, const Locale('en'));
  });

  test('rejects unsupported locales', () async {
    final repository = FakeLocaleRepository(null);
    final container = ProviderContainer(
      overrides: [localeRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);

    await expectLater(
      container
          .read(localeControllerProvider.notifier)
          .setLocale(const Locale('hi')),
      throwsArgumentError,
    );
  });
}
