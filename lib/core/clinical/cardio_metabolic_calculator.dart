import 'dart:math' as math;

enum BiologicalSex { male, female }

enum ActivityLevel {
  sedentary(1.2, 'Sedentary', 'Desk job / minimal exercise'),
  light(1.375, 'Lightly Active', '1-3 sessions/week'),
  moderate(1.55, 'Moderately Active', '3-5 sessions/week'),
  active(1.725, 'Very Active', '6-7 vigorous sessions/week'),
  veryActive(1.9, 'Athletic / Physical', 'Intense daily training');

  final double multiplier;
  final String label;
  final String description;

  const ActivityLevel(this.multiplier, this.label, this.description);

  static ActivityLevel fromName(String name) {
    return ActivityLevel.values.firstWhere(
      (level) => level.name.toLowerCase() == name.toLowerCase(),
      orElse: () => ActivityLevel.moderate,
    );
  }
}

enum CardioRiskTier {
  low('LOW', 'Low (< 5%)', 'Routine preventive monitoring every 12 months.'),
  borderline(
    'BORDERLINE',
    'Borderline (5.0% - 7.4%)',
    'Reinforce lifestyle optimization, DASH sodium reduction, and lipid review.',
  ),
  intermediate(
    'INTERMEDIATE',
    'Intermediate (7.5% - 19.9%)',
    'Discuss statin therapy and aggressive blood pressure titration with cardiology.',
  ),
  high(
    'HIGH',
    'High (>= 20%)',
    'High 10-year vascular event risk. Prioritize urgent specialist risk mitigation.',
  );

  final String code;
  final String label;
  final String guidance;

  const CardioRiskTier(this.code, this.label, this.guidance);

  static CardioRiskTier fromCode(String code) {
    return CardioRiskTier.values.firstWhere(
      (t) => t.code == code.toUpperCase(),
      orElse: () => CardioRiskTier.low,
    );
  }
}

class CardioMetabolicCalculationResult {
  final double bmi;
  final String bmiCategory;
  final double bmrKcal;
  final double tdeeKcal;
  final double framinghamRiskPercent;
  final CardioRiskTier riskTier;
  final List<String> clinicalRecommendations;

  const CardioMetabolicCalculationResult({
    required this.bmi,
    required this.bmiCategory,
    required this.bmrKcal,
    required this.tdeeKcal,
    required this.framinghamRiskPercent,
    required this.riskTier,
    required this.clinicalRecommendations,
  });
}

/// Pure clinical calculation engine implementing Mifflin-St Jeor metabolic rates
/// and D'Agostino (2008) 10-year Framingham general cardiovascular risk.
class CardioMetabolicCalculator {
  const CardioMetabolicCalculator();

  /// Computes Body Mass Index (kg/m^2).
  double calculateBmi({required double weightKg, required double heightCm}) {
    final heightM = heightCm / 100.0;
    if (heightM <= 0) return 0.0;
    final raw = weightKg / (heightM * heightM);
    return _round1(raw);
  }

  /// Classifies BMI according to WHO adult clinical thresholds.
  String classifyBmi(double bmi) {
    if (bmi < 18.5) return 'Underweight';
    if (bmi < 25.0) return 'Optimal Weight';
    if (bmi < 30.0) return 'Overweight';
    return 'Class I+ Obesity';
  }

  /// Computes Resting/Basal Metabolic Rate using the Mifflin-St Jeor equation.
  double calculateBmr({
    required double weightKg,
    required double heightCm,
    required int age,
    required BiologicalSex sex,
  }) {
    final sexOffset = sex == BiologicalSex.male ? 5.0 : -161.0;
    final raw = (10.0 * weightKg) + (6.25 * heightCm) - (5.0 * age) + sexOffset;
    return _round1(math.max(raw, 600.0));
  }

  /// Computes Total Daily Energy Expenditure (kcal/day).
  double calculateTdee({
    required double bmrKcal,
    required ActivityLevel activityLevel,
  }) {
    return _round1(bmrKcal * activityLevel.multiplier);
  }

  /// Computes 10-year Framingham General CVD Risk % using D'Agostino et al. (2008).
  double calculateFraminghamRiskPercent({
    required int age,
    required BiologicalSex sex,
    required int systolicBp,
    required double totalCholesterolMgDl,
    required double hdlCholesterolMgDl,
    required bool isSmoker,
    required bool hasDiabetes,
    required bool onBpTreatment,
  }) {
    final clampedAge = age.clamp(30, 79).toDouble();
    final clampedSbp = systolicBp.clamp(80, 240).toDouble();
    final clampedTc = totalCholesterolMgDl.clamp(100.0, 450.0);
    final clampedHdl = hdlCholesterolMgDl.clamp(15.0, 120.0);

    final lnAge = math.log(clampedAge);
    final lnTc = math.log(clampedTc);
    final lnHdl = math.log(clampedHdl);
    final lnSbp = math.log(clampedSbp);
    final smokerVal = isSmoker ? 1.0 : 0.0;
    final diabetesVal = hasDiabetes ? 1.0 : 0.0;

    final double sumBetaX;
    final double baselineSurvival;
    final double meanBetaX;

    if (sex == BiologicalSex.male) {
      final sbpBeta = onBpTreatment ? 1.99881 : 1.93303;
      sumBetaX =
          (3.06117 * lnAge) +
          (1.12370 * lnTc) +
          (-0.93263 * lnHdl) +
          (sbpBeta * lnSbp) +
          (0.65451 * smokerVal) +
          (0.57367 * diabetesVal);
      baselineSurvival = 0.88936;
      meanBetaX = 23.9802;
    } else {
      final sbpBeta = onBpTreatment ? 2.82263 : 2.76157;
      sumBetaX =
          (2.32888 * lnAge) +
          (1.20904 * lnTc) +
          (-0.70833 * lnHdl) +
          (sbpBeta * lnSbp) +
          (0.52873 * smokerVal) +
          (0.69154 * diabetesVal);
      baselineSurvival = 0.95012;
      meanBetaX = 26.1931;
    }

    final exponent = math.exp(sumBetaX - meanBetaX);
    final riskFraction = 1.0 - math.pow(baselineSurvival, exponent);
    final riskPercent = (riskFraction * 100.0).clamp(0.1, 99.0);
    return _round1(riskPercent);
  }

  CardioRiskTier classifyRiskTier(double riskPercent) {
    if (riskPercent < 5.0) return CardioRiskTier.low;
    if (riskPercent < 7.5) return CardioRiskTier.borderline;
    if (riskPercent < 20.0) return CardioRiskTier.intermediate;
    return CardioRiskTier.high;
  }

  /// Evaluates complete metabolic & cardiovascular profile in one pass.
  CardioMetabolicCalculationResult evaluate({
    required int age,
    required BiologicalSex sex,
    required double heightCm,
    required double weightKg,
    required ActivityLevel activityLevel,
    required int systolicBp,
    required double totalCholesterolMgDl,
    required double hdlCholesterolMgDl,
    required bool isSmoker,
    required bool hasDiabetes,
    required bool onBpTreatment,
  }) {
    final bmi = calculateBmi(weightKg: weightKg, heightCm: heightCm);
    final bmiCategory = classifyBmi(bmi);
    final bmrKcal = calculateBmr(
      weightKg: weightKg,
      heightCm: heightCm,
      age: age,
      sex: sex,
    );
    final tdeeKcal = calculateTdee(
      bmrKcal: bmrKcal,
      activityLevel: activityLevel,
    );
    final riskPercent = calculateFraminghamRiskPercent(
      age: age,
      sex: sex,
      systolicBp: systolicBp,
      totalCholesterolMgDl: totalCholesterolMgDl,
      hdlCholesterolMgDl: hdlCholesterolMgDl,
      isSmoker: isSmoker,
      hasDiabetes: hasDiabetes,
      onBpTreatment: onBpTreatment,
    );
    final tier = classifyRiskTier(riskPercent);

    final recommendations = <String>[];
    if (systolicBp >= 130) {
      recommendations.add(
        'Systolic BP ($systolicBp mmHg) exceeds optimal 120 mmHg target; continue home cuff tracking and sodium restriction (<1500mg/day).',
      );
    }
    if (totalCholesterolMgDl >= 200 || hdlCholesterolMgDl < 40) {
      recommendations.add(
        'Lipid ratio (TC ${totalCholesterolMgDl.round()} / HDL ${hdlCholesterolMgDl.round()} mg/dL) warrants preventive cardiology review.',
      );
    }
    if (bmi >= 25.0) {
      recommendations.add(
        'Caloric deficit targeting ${(tdeeKcal - 400).round()} kcal/day supports gradual 0.4 kg/week visceral fat reduction.',
      );
    }
    if (isSmoker) {
      recommendations.add(
        'Smoking cessation reduces 10-year acute coronary event risk by up to 50% within 24 months.',
      );
    }
    if (recommendations.isEmpty) {
      recommendations.add(
        'Hemodynamic and lipid markers are within primary prevention targets. Maintain ${tdeeKcal.round()} kcal/day energy balance.',
      );
    }

    return CardioMetabolicCalculationResult(
      bmi: bmi,
      bmiCategory: bmiCategory,
      bmrKcal: bmrKcal,
      tdeeKcal: tdeeKcal,
      framinghamRiskPercent: riskPercent,
      riskTier: tier,
      clinicalRecommendations: recommendations,
    );
  }

  double _round1(double value) => (value * 10.0).round() / 10.0;
}
