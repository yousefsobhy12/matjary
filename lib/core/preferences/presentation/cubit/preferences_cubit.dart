import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/core/preferences/domain/entities/app_preferences.dart';
import 'package:matjary/core/preferences/domain/repositories/preferences_repository.dart';
import 'package:matjary/core/preferences/presentation/cubit/preferences_state.dart';

/// The language and theme of the app. It lives as long as the app does.
class PreferencesCubit extends Cubit<PreferencesState> {
  new(this._repository, {required Locale deviceLocale})
    : super(PreferencesState(deviceLanguage: languageOf(deviceLocale)));

  final PreferencesRepository _repository;

  /// Arabic is the fallback for a language the app does not have: the
  /// store's first audience is Arabic-speaking.
  static AppLanguage languageOf(Locale locale) => switch (locale.languageCode) {
    'en' => AppLanguage.english,
    'es' => AppLanguage.spanish,
    _ => AppLanguage.arabic,
  };

  /// Called once before the first frame. If reading fails the app opens
  /// with the defaults: a broken setting must not keep the user out.
  Future<void> load() async {
    final result = await _repository.load();
    if (isClosed) return;
    result.fold(
      (_) {},
      (preferences) => emit(
        PreferencesState(
          deviceLanguage: state.deviceLanguage,
          preferences: preferences,
        ),
      ),
    );
  }

  Future<void> setLanguage(AppLanguage language) => _change(
    state.preferences.copyWith(language: language),
    () => _repository.saveLanguage(language),
  );

  /// Cycles Arabic -> English -> Spanish, for the quick toggle
  /// in the app bar.
  Future<void> toggleLanguage() => setLanguage(switch (state.language) {
    AppLanguage.arabic => AppLanguage.english,
    AppLanguage.english => AppLanguage.spanish,
    AppLanguage.spanish => AppLanguage.arabic,
  });

  Future<void> setThemeMode(AppThemeMode themeMode) => _change(
    state.preferences.copyWith(themeMode: themeMode),
    () => _repository.saveThemeMode(themeMode),
  );

  /// Shows the choice first and saves it after, so the screen never waits.
  Future<void> _change(
    AppPreferences preferences,
    Future<Either<Failure, Unit>> Function() save,
  ) async {
    if (preferences == state.preferences) return;
    // A new state without `saveFailure`: the old error is over.
    emit(
      PreferencesState(
        deviceLanguage: state.deviceLanguage,
        preferences: preferences,
      ),
    );

    final result = await save();
    if (isClosed) return;
    result.fold(
      (failure) => emit(
        PreferencesState(
          deviceLanguage: state.deviceLanguage,
          preferences: state.preferences,
          saveFailure: failure,
        ),
      ),
      (_) {},
    );
  }
}
