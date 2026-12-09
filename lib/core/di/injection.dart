import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:matjary/core/preferences/data/preferences_repository_impl.dart';
import 'package:matjary/core/preferences/domain/repositories/preferences_repository.dart';
import 'package:matjary/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:matjary/core/router/app_router.dart';
import 'package:matjary/features/auth/data/datasources/supabase_auth_data_source.dart';
import 'package:matjary/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:matjary/features/auth/domain/repositories/auth_repository.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The app-wide service locator.
final GetIt getIt = GetIt.instance;

/// Registers the app's dependencies. Manual registration (no
/// injectable, see project decisions); each feature adds its own
/// registrations here as it lands.
///
/// The repositories are injectable so tests can drive the real app
/// with in-memory fakes. [supabaseInitialized] is set by `main` only
/// after a successful `Supabase.initialize` with the `--dart-define`
/// values; without it the auth repository reports a configuration
/// failure and guest browsing carries on.
Future<void> configureDependencies({
  PreferencesRepository? preferencesRepository,
  AuthRepository? authRepository,
  bool supabaseInitialized = false,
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
    ..registerLazySingleton<AuthRepository>(
      () =>
          authRepository ??
          AuthRepositoryImpl(
            supabaseInitialized
                ? SupabaseAuthDataSource(Supabase.instance.client)
                : null,
          ),
    )
    ..registerLazySingleton<AuthCubit>(() => AuthCubit(getIt<AuthRepository>()))
    ..registerLazySingleton<GoRouter>(
      () => createAppRouter(getIt<AuthCubit>()),
    );
}
