import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vitalis_app/core/theme/app_theme.dart';
import 'package:vitalis_app/presentation/cardio_metabolic/cardio_metabolic_view.dart';

import '../helpers/test_helpers.dart';

void main() {
  setUp(() {
    registerTestDependencies();
  });

  testWidgets(
    'CardioMetabolicView renders zero overflows in 800x360 landscape viewport',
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
            home: const CardioMetabolicView(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('10-Year Framingham CVD Risk'), findsOneWidget);
      expect(find.text('BMI'), findsOneWidget);
      expect(find.text('BMR'), findsOneWidget);
      expect(find.text('TDEE'), findsOneWidget);
      expect(find.text('Compute & Save Assessment'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CardioMetabolicView validates out-of-range inputs and saves valid profile',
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
            home: const CardioMetabolicView(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Enter invalid age to verify form validation feedback
      final ageField = find.widgetWithText(TextFormField, '38');
      await tester.enterText(ageField, '10');
      await tester.ensureVisible(find.text('Compute & Save Assessment'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Compute & Save Assessment'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('18-110 yrs'));
      await tester.pumpAndSettle();
      expect(find.text('18-110 yrs'), findsOneWidget);

      // Restore valid age and submit
      await tester.enterText(find.widgetWithText(TextFormField, '10'), '46');
      await tester.ensureVisible(find.text('Compute & Save Assessment'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Compute & Save Assessment'));
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(find.text('Longitudinal Vault History (2)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
