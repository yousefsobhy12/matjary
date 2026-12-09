import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Arabic and English ARB files carry the same keys', () {
    Set<String> keys(String path) {
      final decoded =
          jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
      return decoded.keys.where((key) => !key.startsWith('@')).toSet();
    }

    final english = keys('lib/core/l10n/arb/app_en.arb');
    final arabic = keys('lib/core/l10n/arb/app_ar.arb');
    expect(arabic, english);
    expect(english, isNotEmpty);
  });
}
