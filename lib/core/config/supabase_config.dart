/// Supabase connection settings, injected at build/run time.
///
/// The app only ever receives the project URL and the publishable
/// (anon) key, via `--dart-define` — never hard-coded, and never the
/// service-role/secret key. Row level security is what protects the
/// data; see `docs/backend.md`.
///
/// ```powershell
/// flutter run --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=<publishable-key>
/// ```
///
/// Without both defines the app still opens for guest browsing and
/// auth actions report a configuration failure instead of crashing.
abstract final class SupabaseConfig {
  static const String url = String.fromEnvironment('SUPABASE_URL');

  static const String publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  static bool get isConfigured => url.isNotEmpty && publishableKey.isNotEmpty;

  /// Where confirmation and password-recovery emails send the user
  /// back into the app. This exact URL is on the Supabase Auth
  /// redirect allow-list, and Android declares a matching
  /// intent-filter for the `matjary` scheme.
  static const String authRedirectUrl = 'matjary://auth-callback/';
}
