import 'package:equatable/equatable.dart';

// The names of these values are stored on the user's phone: never rename one.

enum AppLanguage { arabic, english, spanish }

enum AppThemeMode { system, light, dark }

/// The app-wide choices the user makes: language and theme.
///
/// Profile data (name, addresses) is account data and lands with the
/// profile feature (S5/S14); these two are device preferences, so they
/// work for guests and before sign-in.
class AppPreferences extends Equatable {
  const new({this.language, this.themeMode = AppThemeMode.system});

  /// Null until the user picks one: the app then follows the device.
  final AppLanguage? language;
  final AppThemeMode themeMode;

  AppPreferences copyWith({AppLanguage? language, AppThemeMode? themeMode}) {
    return AppPreferences(
      language: language ?? this.language,
      themeMode: themeMode ?? this.themeMode,
    );
  }

  @override
  List<Object?> get props => [language, themeMode];
}
