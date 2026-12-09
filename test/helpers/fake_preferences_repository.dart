import 'package:fpdart/fpdart.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/core/preferences/domain/entities/app_preferences.dart';
import 'package:matjary/core/preferences/domain/repositories/preferences_repository.dart';

/// In-memory preferences, so tests drive the real app and cubit
/// without the platform store.
class FakePreferencesRepository implements PreferencesRepository {
  new([this.stored = const AppPreferences()]);

  AppPreferences stored;
  bool failSaves = false;

  @override
  Future<Either<Failure, AppPreferences>> load() async => Right(stored);

  @override
  Future<Either<Failure, Unit>> saveLanguage(AppLanguage language) async {
    if (failSaves) return const Left(UnexpectedFailure());
    stored = stored.copyWith(language: language);
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> saveThemeMode(AppThemeMode themeMode) async {
    if (failSaves) return const Left(UnexpectedFailure());
    stored = stored.copyWith(themeMode: themeMode);
    return const Right(unit);
  }
}
