import 'package:flutter/widgets.dart';
import 'package:matjary/app.dart';
import 'package:matjary/core/config/supabase_config.dart';
import 'package:matjary/core/di/injection.dart';
import 'package:matjary/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Only the publishable key, only via --dart-define (see
  // SupabaseConfig). Without the defines — or if initialization
  // fails — the app still opens for guest browsing and account
  // actions explain the missing configuration instead of crashing.
  var supabaseInitialized = false;
  if (SupabaseConfig.isConfigured) {
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        publishableKey: SupabaseConfig.publishableKey,
      );
      supabaseInitialized = true;
    } on Object {
      supabaseInitialized = false;
    }
  }

  await configureDependencies(supabaseInitialized: supabaseInitialized);
  // Loaded before the first frame, so the app opens in the saved
  // language and theme instead of flashing the defaults.
  await getIt<PreferencesCubit>().load();
  runApp(const MatjaryApp());
}
