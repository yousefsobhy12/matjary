import 'package:fpdart/fpdart.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/core/preferences/domain/entities/app_preferences.dart';

/// Saves and reads the device preferences. Each choice is saved on its
/// own, so saving one never writes a value the user did not pick.
abstract interface class PreferencesRepository {
  Future<Either<Failure, AppPreferences>> load();

  Future<Either<Failure, Unit>> saveLanguage(AppLanguage language);

  Future<Either<Failure, Unit>> saveThemeMode(AppThemeMode themeMode);
}
