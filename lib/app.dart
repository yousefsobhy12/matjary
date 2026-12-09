import 'package:material_ui/material_ui.dart';
import 'package:matjary/features/home/presentation/pages/start_page.dart';

/// The root widget of Matjary.
class MatjaryApp extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(title: 'Matjary', home: StartPage());
  }
}
