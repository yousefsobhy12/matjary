import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/theme/app_theme.dart';
import 'package:matjary/features/checkout/domain/services/current_location_service.dart';
import 'package:matjary/features/checkout/presentation/widgets/address_map_picker.dart';

import '../../helpers/fake_current_location_service.dart';

void main() {
  late FakeCurrentLocationService service;
  late List<MapPin> located;

  setUp(() {
    service = FakeCurrentLocationService();
    located = [];
  });

  Future<void> pumpButton(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        theme: AppTheme.light(locale),
        home: Scaffold(
          body: Center(
            child: MyLocationButton(
              locationService: service,
              onLocated: located.add,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('success hands the pin back at the current coordinates', (
    tester,
  ) async {
    await pumpButton(tester);

    await tester.tap(find.byIcon(Icons.my_location));
    await tester.pumpAndSettle();

    expect(service.calls, 1);
    expect(located, hasLength(1));
    expect(located.single.latitude, 30.0511);
    expect(located.single.longitude, 31.3656);
  });

  testWidgets('denied permission explains the manual fallback', (tester) async {
    service.result = const CurrentLocationError(
      CurrentLocationFailure.permissionDenied,
    );
    await pumpButton(tester);

    await tester.tap(find.byIcon(Icons.my_location));
    // Not pumpAndSettle: the snackbar auto-dismisses in fake time.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(located, isEmpty);
    expect(
      find.text(
        'Location permission denied. You can still drop the pin manually.',
      ),
      findsOneWidget,
    );
    expect(find.text('Open settings'), findsNothing);
  });

  testWidgets('service off offers the location settings', (tester) async {
    service.result = const CurrentLocationError(
      CurrentLocationFailure.serviceDisabled,
    );
    await pumpButton(tester);

    await tester.tap(find.byIcon(Icons.my_location));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      find.text('Location is off. Turn it on, or drop the pin manually.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Open settings'));
    await tester.pumpAndSettle();
    expect(service.openLocationSettingsCalls, 1);
  });

  testWidgets('denied forever offers the app settings, in Arabic', (
    tester,
  ) async {
    service.result = const CurrentLocationError(
      CurrentLocationFailure.permissionDeniedForever,
    );
    await pumpButton(tester, locale: const Locale('ar'));

    await tester.tap(find.byIcon(Icons.my_location));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      find.text(
        'إذن الموقع محظور. اسمح بيه من الإعدادات، أو حط الدبوس بنفسك على الخريطة.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('افتح الإعدادات'));
    await tester.pumpAndSettle();
    expect(service.openAppSettingsCalls, 1);
  });

  testWidgets('while locating the button spins and ignores taps', (
    tester,
  ) async {
    final gate = Completer<void>();
    service.gate = gate.future;
    await pumpButton(tester);

    await tester.tap(find.byIcon(Icons.my_location));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byType(MyLocationButton), warnIfMissed: false);
    await tester.pump();
    expect(service.calls, 1);

    gate.complete();
    await tester.pumpAndSettle();
    expect(located, hasLength(1));
    expect(find.byIcon(Icons.my_location), findsOneWidget);
  });
}
