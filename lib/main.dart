import 'package:flutter/widgets.dart';
import 'package:matjary/app.dart';
import 'package:matjary/core/di/injection.dart';
import 'package:matjary/core/preferences/presentation/cubit/preferences_cubit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies();
  // Loaded before the first frame, so the app opens in the saved
  // language and theme instead of flashing the defaults.
  await getIt<PreferencesCubit>().load();
  runApp(const MatjaryApp());
}
