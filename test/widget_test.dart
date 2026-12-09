import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/app.dart';
import 'package:matjary/core/widgets/glass_surface.dart';

void main() {
  testWidgets('shows the S2 design showcase', (tester) async {
    await tester.pumpWidget(const MatjaryApp());

    expect(find.text('Matjary · متجري'), findsOneWidget);
    expect(find.text('Design showcase — S2'), findsOneWidget);
    expect(find.text('Primary'), findsWidgets);
    await tester.scrollUntilVisible(
      find.byType(GlassSurface),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byType(GlassSurface), findsOneWidget);
  });

  testWidgets('theme toggle switches between light and dark', (tester) async {
    await tester.pumpWidget(const MatjaryApp());

    MaterialApp app() => tester.widget(find.byType(MaterialApp));
    expect(app().themeMode, ThemeMode.light);

    await tester.tap(find.byIcon(Icons.dark_mode_outlined));
    await tester.pumpAndSettle();
    expect(app().themeMode, ThemeMode.dark);
    expect(find.byIcon(Icons.light_mode), findsOneWidget);

    await tester.tap(find.byIcon(Icons.light_mode));
    await tester.pumpAndSettle();
    expect(app().themeMode, ThemeMode.light);
  });
}
