import 'package:flutter/widgets.dart';
import 'package:matjary/app.dart';
import 'package:matjary/core/di/injection.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies();
  runApp(const MatjaryApp());
}
