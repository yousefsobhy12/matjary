import 'package:fpdart/fpdart.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/core/preferences/domain/entities/app_preferences.dart';
import 'package:matjary/core/preferences/domain/repositories/preferences_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Kept in shared preferences, one key per choice.
class PreferencesRepositoryImpl implements PreferencesRepository {
  new(this._preferences);

  // Stored on the user's phone: never rename these.
  static const String languageKey = 'language';
  static const String themeModeKey = 'theme_mode';

  final SharedPreferencesAsync _preferences;

  @override
  Future<Either<Failure, AppPreferences>> load() async {
    try {
      const defaults = AppPreferences();
      final language = await _preferences.getString(languageKey);
      final themeMode = await _preferences.getString(themeModeKey);
      return Right(
        AppPreferences(
          language: AppLanguage.values.asNameMap()[language],
          themeMode:
              AppThemeMode.values.asNameMap()[themeMode] ?? defaults.themeMode,
        ),
      );
    } on Object {
      return const Left(UnexpectedFailure());
    }
  }

  @override
  Future<Either<Failure, Unit>> saveLanguage(AppLanguage language) =>
      _write(languageKey, language.name);

  @override
  Future<Either<Failure, Unit>> saveThemeMode(AppThemeMode themeMode) =>
      _write(themeModeKey, themeMode.name);

  Future<Either<Failure, Unit>> _write(String key, String value) async {
    try {
      await _preferences.setString(key, value);
      return const Right(unit);
    } on Object {
      return const Left(UnexpectedFailure());
    }
  }
}
