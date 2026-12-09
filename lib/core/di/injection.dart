import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:matjary/core/preferences/data/preferences_repository_impl.dart';
import 'package:matjary/core/preferences/domain/repositories/preferences_repository.dart';
import 'package:matjary/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:matjary/core/router/app_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The app-wide service locator.
final GetIt getIt = GetIt.instance;

/// Registers the app's dependencies. Manual registration (no
/// injectable, see project decisions); each feature adds its own
/// registrations here as it lands.
///
/// [preferencesRepository] is injectable so tests can drive the real
/// app with an in-memory fake instead of the platform store.
Future<void> configureDependencies({
  PreferencesRepository? preferencesRepository,
}) async {
  getIt
    ..registerLazySingleton<PreferencesRepository>(
      () =>
          preferencesRepository ??
          PreferencesRepositoryImpl(SharedPreferencesAsync()),
    )
    ..registerLazySingleton<PreferencesCubit>(
      () => PreferencesCubit(
        getIt<PreferencesRepository>(),
        deviceLocale: WidgetsBinding.instance.platformDispatcher.locale,
      ),
    )
    ..registerLazySingleton<GoRouter>(createAppRouter);
}
