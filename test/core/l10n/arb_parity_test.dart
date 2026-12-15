import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Arabic, English and Spanish ARB files carry the same keys', () {
    Set<String> keys(String path) {
      final decoded =
          jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
      return decoded.keys.where((key) => !key.startsWith('@')).toSet();
    }

    final english = keys('lib/core/l10n/arb/app_en.arb');
    final arabic = keys('lib/core/l10n/arb/app_ar.arb');
    final spanish = keys('lib/core/l10n/arb/app_es.arb');
    expect(arabic, english);
    expect(spanish, english);
    expect(english, isNotEmpty);
  });
}
