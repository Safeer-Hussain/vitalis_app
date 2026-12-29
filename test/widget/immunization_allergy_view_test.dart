import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vitalis_app/core/theme/app_theme.dart';
import 'package:vitalis_app/presentation/immunizations/immunization_allergy_view.dart';

import '../helpers/test_helpers.dart';

void main() {
  setUp(() {
    registerTestDependencies();
  });

  testWidgets(
    'ImmunizationAllergyView renders zero overflows in 800x360 landscape',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 360);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const ImmunizationAllergyView(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Verify unique Hero tag on FAB
      final fab = find.byWidgetPredicate(
        (w) =>
            w is FloatingActionButton &&
            w.heroTag == 'fab_immunization_allergy_add',
      );
      expect(fab, findsOneWidget);
      expect(find.text('CDC CVX Code'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Switch to Allergies master-detail tab in landscape
      await tester.tap(find.text('Allergies').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('SNOMED CT Code'), findsOneWidget);
      expect(find.text('Penicillin'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ImmunizationAllergyView validates AddAllergyModal and saves record',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ImmunizationAllergyView(initialTab: 1),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Open Add Allergy modal via FAB
      await tester.tap(find.text('Add Allergy'));
      await tester.pumpAndSettle();

      // Trigger validation errors on blank submission
      await tester.ensureVisible(find.text('Save Allergy Safety Record'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save Allergy Safety Record'));
      await tester.pumpAndSettle();

      expect(find.text('Allergen name is required'), findsOneWidget);
      expect(find.text('Code required'), findsOneWidget);

      // Fill valid structured allergy fields
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Allergen Name *'),
        'Peanuts',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'SNOMED CT Code *'),
        '91935009',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Reaction Manifestation *'),
        'Generalized hives and wheezing',
      );

      await tester.ensureVisible(find.text('Save Allergy Safety Record'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save Allergy Safety Record'));
      await tester.pumpAndSettle();

      expect(find.text('Peanuts'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
