import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/core/preferences/domain/entities/app_preferences.dart';
import 'package:matjary/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:matjary/core/preferences/presentation/cubit/preferences_state.dart';

import '../../helpers/fake_preferences_repository.dart';

void main() {
  group('PreferencesCubit', () {
    test('Arabic is the fallback for an unsupported device language', () {
      expect(
        PreferencesCubit.languageOf(const Locale('fr')),
        AppLanguage.arabic,
      );
      expect(
        PreferencesCubit.languageOf(const Locale('en')),
        AppLanguage.english,
      );
      expect(
        PreferencesCubit.languageOf(const Locale('ar')),
        AppLanguage.arabic,
      );
      expect(
        PreferencesCubit.languageOf(const Locale('es')),
        AppLanguage.spanish,
      );
    });

    blocTest<PreferencesCubit, PreferencesState>(
      'load emits the saved preferences',
      build: () => PreferencesCubit(
        FakePreferencesRepository(
          const AppPreferences(
            language: AppLanguage.arabic,
            themeMode: AppThemeMode.dark,
          ),
        ),
        deviceLocale: const Locale('en'),
      ),
      act: (cubit) => cubit.load(),
      expect: () => [
        const PreferencesState(
          deviceLanguage: AppLanguage.english,
          preferences: AppPreferences(
            language: AppLanguage.arabic,
            themeMode: AppThemeMode.dark,
          ),
        ),
      ],
    );

    blocTest<PreferencesCubit, PreferencesState>(
      'setLanguage shows the choice and saves it',
      build: () => PreferencesCubit(
        FakePreferencesRepository(),
        deviceLocale: const Locale('en'),
      ),
      act: (cubit) => cubit.setLanguage(AppLanguage.arabic),
      expect: () => [
        const PreferencesState(
          deviceLanguage: AppLanguage.english,
          preferences: AppPreferences(language: AppLanguage.arabic),
        ),
      ],
      verify: (cubit) => expect(cubit.state.locale, const Locale('ar')),
    );

    blocTest<PreferencesCubit, PreferencesState>(
      'a failed save keeps the choice visible and reports the failure',
      build: () => PreferencesCubit(
        FakePreferencesRepository()..failSaves = true,
        deviceLocale: const Locale('en'),
      ),
      act: (cubit) => cubit.setThemeMode(AppThemeMode.dark),
      expect: () => [
        const PreferencesState(
          deviceLanguage: AppLanguage.english,
          preferences: AppPreferences(themeMode: AppThemeMode.dark),
        ),
        const PreferencesState(
          deviceLanguage: AppLanguage.english,
          preferences: AppPreferences(themeMode: AppThemeMode.dark),
          saveFailure: UnexpectedFailure(),
        ),
      ],
    );
  });
}
