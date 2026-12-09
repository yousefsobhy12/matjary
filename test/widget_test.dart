import 'package:flutter_test/flutter_test.dart';
import 'package:matjary/app.dart';

void main() {
  testWidgets('shows the Matjary start page', (tester) async {
    await tester.pumpWidget(const MatjaryApp());

    expect(find.text('Matjary'), findsOneWidget);
    expect(find.text('متجري'), findsOneWidget);
  });
}
