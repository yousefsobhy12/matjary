import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/gen/app_localizations.dart';

void main() {
  test('Spanish is a supported locale with real translations', () async {
    expect(AppLocalizations.supportedLocales, contains(const Locale('es')));

    final es = await AppLocalizations.delegate.load(const Locale('es'));
    expect(es.appTitle, 'Matjary');
    expect(es.homeGreeting, 'Hola');
    expect(es.checkoutTitle, 'Finalizar compra');
    expect(es.languageSpanish, 'Español');
    // Password reset is a code, not a link, in Spanish too.
    expect(es.sendResetCode, 'Enviar código');
    expect(es.authForgotSubtitle, contains('código de 6 dígitos'));
    expect(es.authResetSubtitle('a@b.com'), contains('a@b.com'));
    // Plurals follow Spanish rules.
    expect(es.cartItemsCount(1), '1 artículo');
    expect(es.cartItemsCount(3), '3 artículos');
  });
}
