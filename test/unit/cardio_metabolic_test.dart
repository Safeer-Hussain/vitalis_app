import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vitalis_app/core/clinical/cardio_metabolic_calculator.dart';
import 'package:vitalis_app/data/models/biomarker_model.dart';
import 'package:vitalis_app/data/models/cardio_metabolic_model.dart';
import 'package:vitalis_app/data/models/lab_report_model.dart';
import 'package:vitalis_app/data/models/prescription_model.dart';
import 'package:vitalis_app/data/models/vital_reading_model.dart';
import 'package:vitalis_app/data/repositories/cardio_metabolic_repository_impl.dart';
import 'package:vitalis_app/presentation/cardio_metabolic/cardio_metabolic_notifier.dart';

import '../helpers/test_helpers.dart';

void main() {
  group('Sprint 26: CardioMetabolicCalculator Clinical Math Tests', () {
    const calculator = CardioMetabolicCalculator();

    test('Computes WHO BMI and categorizes clinical weight strata', () {
      expect(calculator.calculateBmi(weightKg: 52.0, heightCm: 175.0), 17.0);
      expect(calculator.classifyBmi(17.0), 'Underweight');

      expect(calculator.calculateBmi(weightKg: 74.2, heightCm: 176.0), 24.0);
      expect(calculator.classifyBmi(24.0), 'Optimal Weight');

      expect(calculator.calculateBmi(weightKg: 85.0, heightCm: 175.0), 27.8);
      expect(calculator.classifyBmi(27.8), 'Overweight');

      expect(calculator.calculateBmi(weightKg: 102.0, heightCm: 175.0), 33.3);
      expect(calculator.classifyBmi(33.3), 'Class I+ Obesity');
    });

    test('Computes Mifflin-St Jeor BMR and TDEE for male and female sex', () {
      final maleBmr = calculator.calculateBmr(
        weightKg: 74.2,
        heightCm: 176.0,
        age: 38,
        sex: BiologicalSex.male,
      );
      expect(maleBmr, 1657.0);
      expect(
        calculator.calculateTdee(
          bmrKcal: maleBmr,
          activityLevel: ActivityLevel.moderate,
        ),
        2568.4,
      );

      final femaleBmr = calculator.calculateBmr(
        weightKg: 62.0,
        heightCm: 165.0,
        age: 40,
        sex: BiologicalSex.female,
      );
      expect(femaleBmr, 1290.3);
    });

    test('Calibrates DAgostino 2008 10-year Framingham CVD risk scores', () {
      // Canonical female calibration benchmark (~5.3%)
      final femaleRisk = calculator.calculateFraminghamRiskPercent(
        age: 55,
        sex: BiologicalSex.female,
        systolicBp: 120,
        totalCholesterolMgDl: 213,
        hdlCholesterolMgDl: 50,
        isSmoker: false,
        hasDiabetes: false,
        onBpTreatment: false,
      );
      expect(femaleRisk, closeTo(5.3, 0.4));
      expect(
        calculator.classifyRiskTier(femaleRisk),
        CardioRiskTier.borderline,
      );

      // Canonical male calibration benchmark (~10.2%)
      final maleRisk = calculator.calculateFraminghamRiskPercent(
        age: 55,
        sex: BiologicalSex.male,
        systolicBp: 120,
        totalCholesterolMgDl: 213,
        hdlCholesterolMgDl: 50,
        isSmoker: false,
        hasDiabetes: false,
        onBpTreatment: false,
      );
      expect(maleRisk, closeTo(10.2, 0.5));
      expect(
        calculator.classifyRiskTier(maleRisk),
        CardioRiskTier.intermediate,
      );

      // High-risk smoker + diabetic + hypertensive male
      final highRiskEval = calculator.evaluate(
        age: 66,
        sex: BiologicalSex.male,
        heightCm: 174,
        weightKg: 96,
        activityLevel: ActivityLevel.sedentary,
        systolicBp: 162,
        totalCholesterolMgDl: 255,
        hdlCholesterolMgDl: 34,
        isSmoker: true,
        hasDiabetes: true,
        onBpTreatment: true,
      );
      expect(highRiskEval.riskTier, CardioRiskTier.high);
      expect(highRiskEval.framinghamRiskPercent, greaterThanOrEqualTo(20.0));
      expect(
        highRiskEval.clinicalRecommendations.length,
        greaterThanOrEqualTo(3),
      );
    });
  });

  group('Sprint 26: CardioMetabolicNotifier State & Persistence Tests', () {
    late FakeCardioMetabolicRepository fakeRepo;
    late ProviderContainer container;

    setUp(() {
      fakeRepo = FakeCardioMetabolicRepository();
      registerTestDependencies(cardioMetabolic: fakeRepo);
      container = ProviderContainer();
    });

    tearDown(() {
      container.dispose();
    });

    test('Loads seeded assessment history and baseline EHR inputs', () async {
      container.read(cardioMetabolicNotifierProvider);
      await Future.delayed(const Duration(milliseconds: 50));

      final state = container.read(cardioMetabolicNotifierProvider);
      expect(state.isLoading, isFalse);
      expect(state.history.length, 1);
      expect(state.syncedBaseline?.systolicBp, 132);
      expect(state.latestEvaluation?.riskTier, CardioRiskTier.low);
    });

    test('Computes and persists assessment immutably to repository', () async {
      container.read(cardioMetabolicNotifierProvider);
      await Future.delayed(const Duration(milliseconds: 50));
      final notifier = container.read(cardioMetabolicNotifierProvider.notifier);

      final saved = await notifier.computeAndSaveAssessment(
        age: 58,
        biologicalSex: BiologicalSex.male,
        heightCm: 178,
        weightKg: 92,
        activityLevel: ActivityLevel.light,
        systolicBp: 148,
        totalCholesterol: 235,
        hdlCholesterol: 38,
        isSmoker: true,
        hasDiabetes: false,
        onBpTreatment: true,
      );

      final state = container.read(cardioMetabolicNotifierProvider);
      expect(state.history.length, 2);
      expect(state.history.first.id, saved.id);
      expect(fakeRepo.assessments.first.id, saved.id);
      expect(saved.framinghamRiskPercent, greaterThan(15.0));

      await notifier.deleteAssessment(saved.id);
      final afterDelete = container.read(cardioMetabolicNotifierProvider);
      expect(afterDelete.history.length, 1);
    });

    test('Syncs live EHR clinical baseline from repositories', () async {
      container.read(cardioMetabolicNotifierProvider);
      await Future.delayed(const Duration(milliseconds: 50));
      final notifier = container.read(cardioMetabolicNotifierProvider.notifier);

      final synced = await notifier.syncFromLiveClinicalRecords();
      expect(synced.systolicBp, 132);
      expect(synced.totalCholesterol, 210.0);
      expect(synced.onBpTreatment, isTrue);
    });
  });

  group('Sprint 26: Model Serialization & Cross-Repo Baseline Tests', () {
    test('CardioMetabolicModel serializes and deserializes losslessly', () {
      final model = CardioMetabolicModel(
        id: 'cm_roundtrip',
        timestamp: DateTime(2026, 12, 14, 10, 0),
        age: 45,
        biologicalSex: BiologicalSex.female,
        heightCm: 164.5,
        weightKg: 61.2,
        activityLevel: ActivityLevel.active,
        systolicBp: 126,
        totalCholesterol: 192.0,
        hdlCholesterol: 58.0,
        isSmoker: false,
        hasDiabetes: false,
        onBpTreatment: true,
        bmi: 22.6,
        bmrKcal: 1324.1,
        tdeeKcal: 2284.1,
        framinghamRiskPercent: 3.1,
        riskTier: CardioRiskTier.low,
      );

      final restored = CardioMetabolicModel.fromMap(model.toMap());
      expect(restored.id, model.id);
      expect(restored.biologicalSex, BiologicalSex.female);
      expect(restored.activityLevel, ActivityLevel.active);
      expect(restored.systolicBp, 126);
      expect(restored.onBpTreatment, isTrue);
      expect(restored.framinghamRiskPercent, 3.1);
      expect(restored.riskTier, CardioRiskTier.low);
    });

    test(
      'CardioMetabolicRepositoryImpl correlates live vitals, lipids, and Rx',
      () async {
        final vitalsRepo = FakeVitalsRepository()
          ..vitals.add(
            VitalReadingModel(
              id: 'v_sync',
              timestamp: DateTime.now(),
              sensorType: 'CARDIO_CUFF',
              systolic: 136,
              diastolic: 86,
            ),
          );
        final labRepo = FakeLabRepository()
          ..reports.add(
            LabReportModel(
              id: 'lab_sync',
              title: 'Lipid Panel',
              panelCode: 'LIPID-01',
              category: 'Cardiovascular',
              collectionDate: DateTime.now(),
              orderingPhysician: 'Dr. Sarah Chen',
              status: 'FINAL',
              isBookmarked: false,
              clinicalNotes: 'Annual screen',
              biomarkers: const [
                BiomarkerModel(
                  id: 'bm_tc',
                  reportId: 'lab_sync',
                  name: 'Total Cholesterol',
                  code: 'CHOL',
                  value: 215.0,
                  unit: 'mg/dL',
                  minRange: 125.0,
                  maxRange: 200.0,
                  clinicalStatus: 'ELEVATED',
                ),
                BiomarkerModel(
                  id: 'bm_hdl',
                  reportId: 'lab_sync',
                  name: 'HDL Cholesterol',
                  code: 'HDL',
                  value: 44.0,
                  unit: 'mg/dL',
                  minRange: 40.0,
                  maxRange: 80.0,
                  clinicalStatus: 'OPTIMAL',
                ),
              ],
            ),
          );
        final rxRepo = FakePrescriptionRepository()
          ..prescriptions.add(
            const PrescriptionModel(
              id: 'rx_sync',
              medicationName: 'Lisinopril',
              dosage: '10 mg',
              instructions: 'Daily',
              frequency: 'Morning',
              pillsRemaining: 20,
              totalPills: 30,
              dosesTakenToday: 1,
              dailyTargetDoses: 1,
              prescribingDoctor: 'Dr. Sarah Chen',
              refillStatus: 'NORMAL',
            ),
          );

        final repoImpl = CardioMetabolicRepositoryImpl(
          vitalsRepo,
          labRepo,
          rxRepo,
        );

        final baseline = await repoImpl.resolveClinicalBaseline();
        expect(baseline.systolicBp, 136);
        expect(baseline.totalCholesterol, 215.0);
        expect(baseline.hdlCholesterol, 44.0);
        expect(baseline.onBpTreatment, isTrue);
      },
    );
  });
}
