import 'package:dl_ritsumeikan_mobile/main.dart';
import 'package:dl_ritsumeikan_mobile/models/building.dart';
import 'package:dl_ritsumeikan_mobile/providers/campus_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('App renders without crash', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          campusesProvider.overrideWith((ref) async => fallbackCampuses),
          forecastSlotsProvider.overrideWith((ref) async => const ['08:00', '09:00']),
          buildingsProvider.overrideWith(
            (ref, campusId) async => <Building>[],
          ),
        ],
        child: const BikeParkApp(),
      ),
    );
    expect(find.byType(MaterialApp), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.textContaining('Forecasts are generated at 08:00, 09:00 JST'), findsOneWidget);
    expect(find.text('08:00'), findsWidgets);
    expect(find.text('09:00'), findsOneWidget);
  });
}
