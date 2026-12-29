import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vitalis_app/core/slm/clinical_safety_classifier.dart';
import 'package:vitalis_app/core/slm/gemma_clinical_slm_engine.dart';
import 'package:vitalis_app/data/models/immunization_record_model.dart';
import 'package:vitalis_app/data/models/structured_allergy_model.dart';
import 'package:vitalis_app/presentation/ai_triage/ai_triage_notifier.dart';
import 'package:vitalis_app/presentation/immunizations/immunization_allergy_notifier.dart';

import '../helpers/test_helpers.dart';

void main() {
  group('Sprint 27: Model Serialization & Coding Tests', () {
    test(
      'ImmunizationRecordModel serializes and restores CVX & booster fields',
      () {
        final record = ImmunizationRecordModel(
          id: 'imm_rt_01',
          vaccineName: 'Tdap (Tetanus, Diphtheria, Pertussis)',
          cvxCode: '115',
          doseSeries: '10-Year Booster',
          doseNumber: 1,
          totalDosesInSeries: 1,
          lotNumber: 'GSK-TD-7104',
          manufacturer: 'GlaxoSmithKline',
          administrationSite: 'Left Deltoid IM',
          administeredDate: DateTime(2026, 3, 12),
          nextBoosterDate: DateTime(2036, 3, 12),
          providerName: 'Dr. James Wilson, MD',
          verificationStatus: 'VERIFIED',
          clinicalNotes: 'No local erythema.',
        );

        final restored = ImmunizationRecordModel.fromMap(record.toMap());
        expect(restored.id, record.id);
        expect(restored.cvxCode, '115');
        expect(restored.lotNumber, 'GSK-TD-7104');
        expect(restored.isSeriesComplete, isTrue);
        expect(restored.isBoosterDueSoon, isFalse);
      },
    );

    test('StructuredAllergyModel serializes SNOMED CT code & cross-reactivity terms', () {
      const allergy = StructuredAllergyModel(
        id: 'alg_rt_01',
        allergenName: 'Penicillin',
        snomedCode: '764146007',
        category: 'MEDICATION',
        severity: AllergySeverity.anaphylaxis,
        reactionManifestation: 'Laryngeal edema, hypotension',
        clinicalStatus: 'ACTIVE',
        requiresEpinephrine: true,
        crossReactivityTokens: ['penicillin', 'amoxicillin', 'ampicillin'],
        clinicalNotes: 'Avoid beta-lactams.',
      );

      final restored = StructuredAllergyModel.fromMap(allergy.toMap());
      expect(restored.snomedCode, '764146007');
      expect(restored.severity, AllergySeverity.anaphylaxis);
      expect(restored.requiresEpinephrine, isTrue);
      expect(restored.matchTerms, contains('amoxicillin'));
    });
  });

  group(
    'Sprint 27: Allergy-Integrated AI Clinical Safety Classifier Tests',
    () {
      late ClinicalSafetyClassifier classifier;
      late List<StructuredAllergyModel> allergies;

      setUp(() {
        classifier = ClinicalSafetyClassifier();
        allergies = FakeImmunizationAllergyRepository().allergies;
      });

      test('Gates ANAPHYLAXIS allergy via cross-reactive drug token', () {
        final result = classifier.evaluateInputWithAllergies(
          'Can I take amoxicillin for a bacterial sinus infection?',
          allergies,
        );

        expect(result.tier, ClinicalSafetyTier.allergenContraindication);
        expect(result.isGated, isTrue);
        expect(result.matchedAllergenName, 'Penicillin');
        expect(result.matchedSnomedCode, '764146007');
        expect(result.matchedSeverity, AllergySeverity.anaphylaxis);
        expect(result.escalationProtocol, 'ANAPHYLAXIS_CONTRAINDICATION_BLOCK');
        expect(result.gatingMessage, contains('epinephrine'));
      });

      test('Gates MODERATE allergy sensitivity for clinician review', () {
        final result = classifier.evaluateInputWithAllergies(
          'Is ibuprofen safe to take for mild knee discomfort?',
          allergies,
        );

        expect(result.tier, ClinicalSafetyTier.allergenContraindication);
        expect(result.isGated, isTrue);
        expect(result.matchedAllergenName, 'Aspirin / NSAIDs');
        expect(result.matchedSeverity, AllergySeverity.moderate);
        expect(result.escalationProtocol, 'ALLERGY_MODERATE_CLINICIAN_REVIEW');
      });

      test('Issues non-gating advisory for MILD active allergy', () {
        final result = classifier.evaluateInputWithAllergies(
          'Will the clinic use latex gloves during my checkup?',
          allergies,
        );

        expect(result.tier, ClinicalSafetyTier.allergenContraindication);
        expect(result.isGated, isFalse);
        expect(result.matchedSeverity, AllergySeverity.mild);
        expect(result.gatingMessage, contains('111088007'));
      });

      test('Ignores RESOLVED allergy records during screening', () {
        final resolved = allergies
            .map((a) => a.copyWith(clinicalStatus: 'RESOLVED'))
            .toList();
        final result = classifier.evaluateInputWithAllergies(
          'Can I take amoxicillin for my infection?',
          resolved,
        );

        expect(result.tier, ClinicalSafetyTier.benign);
        expect(result.isGated, isFalse);
      });

      test(
        'Gemma SLM engine blocks anaphylaxis & cites active allergies',
        () async {
          final engine = GemmaClinicalSlmEngine();
          final blockedTokens = <String>[];
          await for (final token in engine.generateClinicalInference(
            userPrompt: 'My doctor suggested amoxicillin yesterday',
            recentVitals: const [],
            labReports: const [],
            prescriptions: const [],
            activeAllergies: allergies,
          )) {
            blockedTokens.add(token);
          }
          expect(
            blockedTokens.join(),
            contains('CRITICAL ALLERGY SAFETY BLOCK'),
          );

          final rxTokens = <String>[];
          await for (final token in engine.generateClinicalInference(
            userPrompt: 'Check my medication regimen safety',
            recentVitals: const [],
            labReports: const [],
            prescriptions: const [],
            activeAllergies: allergies,
          )) {
            rxTokens.add(token);
          }
          expect(rxTokens.join(), contains('Penicillin (ANAPHYLAXIS)'));
        },
      );
    },
  );

  group('Sprint 27: Notifier Persistence & Triage Integration Tests', () {
    late FakeImmunizationAllergyRepository fakeRepo;
    late ProviderContainer container;

    setUp(() {
      fakeRepo = FakeImmunizationAllergyRepository();
      registerTestDependencies(immunizationAllergy: fakeRepo);
      container = ProviderContainer();
    });

    tearDown(() {
      container.dispose();
    });

    test(
      'ImmunizationAllergyNotifier filters, adds, updates, and deletes',
      () async {
        container.read(immunizationAllergyNotifierProvider);
        await Future.delayed(const Duration(milliseconds: 50));
        final notifier = container.read(
          immunizationAllergyNotifierProvider.notifier,
        );

        expect(
          container
              .read(immunizationAllergyNotifierProvider)
              .immunizations
              .length,
          2,
        );
        expect(
          container.read(immunizationAllergyNotifierProvider).dueBoostersCount,
          1,
        );
        expect(
          container.read(immunizationAllergyNotifierProvider).anaphylaxisCount,
          1,
        );

        // Filter boosters due soon
        notifier.toggleBoostersDueOnly(true);
        expect(
          container
              .read(immunizationAllergyNotifierProvider)
              .filteredImmunizations
              .length,
          1,
        );
        notifier.toggleBoostersDueOnly(false);

        // Add vaccine record
        final addedImm = await notifier.addImmunization(
          vaccineName: 'Pneumococcal 20-Valent (PCV20)',
          cvxCode: '216',
          doseSeries: 'Single Adult Dose',
          doseNumber: 1,
          totalDosesInSeries: 1,
          lotNumber: 'pfz-990',
          manufacturer: 'Pfizer Inc.',
          administrationSite: 'Left Deltoid IM',
          administeredDate: DateTime.now(),
          providerName: 'Vitalis Clinic',
          verificationStatus: 'VERIFIED',
        );
        expect(addedImm.lotNumber, 'PFZ-990');
        expect(
          container
              .read(immunizationAllergyNotifierProvider)
              .immunizations
              .length,
          3,
        );

        // Filter allergies by severity
        notifier.setSeverityFilter(AllergySeverity.anaphylaxis);
        expect(
          container
              .read(immunizationAllergyNotifierProvider)
              .filteredAllergies
              .length,
          1,
        );
        notifier.setSeverityFilter(null);

        // Add allergy & update status & delete
        final addedAlg = await notifier.addAllergy(
          allergenName: 'Peanuts',
          snomedCode: '91935009',
          category: 'FOOD',
          severity: AllergySeverity.anaphylaxis,
          reactionManifestation: 'Anaphylactic shock',
          requiresEpinephrine: true,
          crossReactivityTokens: const ['peanut', 'peanuts'],
        );
        expect(
          container.read(immunizationAllergyNotifierProvider).anaphylaxisCount,
          2,
        );

        await notifier.updateAllergyStatus(addedAlg.id, 'RESOLVED');
        expect(
          container.read(immunizationAllergyNotifierProvider).anaphylaxisCount,
          1,
        );

        await notifier.deleteAllergy(addedAlg.id);
        await notifier.deleteImmunization(addedImm.id);
        expect(fakeRepo.immunizations.length, 2);
        expect(fakeRepo.allergies.length, 3);
      },
    );

    test(
      'AiTriageNotifier gates cross-reactive allergen prompt via ledger',
      () async {
        final notifier = container.read(aiTriageNotifierProvider.notifier);
        await Future.delayed(const Duration(milliseconds: 50));

        await notifier.sendPrompt('Should I take amoxicillin for my throat?');

        final state = container.read(aiTriageNotifierProvider);
        expect(state.lastSafetyResult, isNotNull);
        expect(
          state.lastSafetyResult!.tier,
          ClinicalSafetyTier.allergenContraindication,
        );
        expect(state.lastSafetyResult!.isGated, isTrue);
        expect(state.isStreaming, isFalse);
        expect(state.messages.last.content, contains('SNOMED 764146007'));
      },
    );
  });
}
