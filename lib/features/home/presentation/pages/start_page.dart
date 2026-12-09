import 'package:material_ui/material_ui.dart';

/// Temporary start page shown until the real home screen lands in S6.
///
/// It carries the store name only: no placeholder buttons or dead actions.
class StartPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.storefront_outlined, size: 64),
            const SizedBox(height: 16),
            Text('Matjary', style: textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text('متجري', style: textTheme.titleMedium),
          ],
        ),
      ),
    );
  }
}
