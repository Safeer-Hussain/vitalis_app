import '../../core/clinical/cardio_metabolic_calculator.dart';

class ClinicalBaselineInputs {
  final int systolicBp;
  final double totalCholesterol;
  final double hdlCholesterol;
  final bool onBpTreatment;
  final bool hasDiabetesIndicator;
  final String? syncedSourceSummary;

  const ClinicalBaselineInputs({
    required this.systolicBp,
    required this.totalCholesterol,
    required this.hdlCholesterol,
    required this.onBpTreatment,
    required this.hasDiabetesIndicator,
    this.syncedSourceSummary,
  });
}

class CardioMetabolicModel {
  final String id;
  final DateTime timestamp;
  final int age;
  final BiologicalSex biologicalSex;
  final double heightCm;
  final double weightKg;
  final ActivityLevel activityLevel;
  final int systolicBp;
  final double totalCholesterol;
  final double hdlCholesterol;
  final bool isSmoker;
  final bool hasDiabetes;
  final bool onBpTreatment;
  final double bmi;
  final double bmrKcal;
  final double tdeeKcal;
  final double framinghamRiskPercent;
  final CardioRiskTier riskTier;

  const CardioMetabolicModel({
    required this.id,
    required this.timestamp,
    required this.age,
    required this.biologicalSex,
    required this.heightCm,
    required this.weightKg,
    required this.activityLevel,
    required this.systolicBp,
    required this.totalCholesterol,
    required this.hdlCholesterol,
    required this.isSmoker,
    required this.hasDiabetes,
    required this.onBpTreatment,
    required this.bmi,
    required this.bmrKcal,
    required this.tdeeKcal,
    required this.framinghamRiskPercent,
    required this.riskTier,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'age': age,
      'biological_sex': biologicalSex.name,
      'height_cm': heightCm,
      'weight_kg': weightKg,
      'activity_level': activityLevel.name,
      'systolic_bp': systolicBp,
      'total_cholesterol': totalCholesterol,
      'hdl_cholesterol': hdlCholesterol,
      'is_smoker': isSmoker ? 1 : 0,
      'has_diabetes': hasDiabetes ? 1 : 0,
      'on_bp_treatment': onBpTreatment ? 1 : 0,
      'bmi': bmi,
      'bmr_kcal': bmrKcal,
      'tdee_kcal': tdeeKcal,
      'framingham_risk_percent': framinghamRiskPercent,
      'risk_tier': riskTier.code,
    };
  }

  factory CardioMetabolicModel.fromMap(Map<String, dynamic> map) {
    final sexStr = map['biological_sex'] as String? ?? 'male';
    final sex = sexStr.toLowerCase() == 'female'
        ? BiologicalSex.female
        : BiologicalSex.male;

    return CardioMetabolicModel(
      id: map['id'] as String,
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int),
      age: map['age'] as int? ?? 42,
      biologicalSex: sex,
      heightCm: (map['height_cm'] as num).toDouble(),
      weightKg: (map['weight_kg'] as num).toDouble(),
      activityLevel: ActivityLevel.fromName(
        map['activity_level'] as String? ?? 'moderate',
      ),
      systolicBp: map['systolic_bp'] as int,
      totalCholesterol: (map['total_cholesterol'] as num).toDouble(),
      hdlCholesterol: (map['hdl_cholesterol'] as num).toDouble(),
      isSmoker: (map['is_smoker'] as int? ?? 0) == 1,
      hasDiabetes: (map['has_diabetes'] as int? ?? 0) == 1,
      onBpTreatment: (map['on_bp_treatment'] as int? ?? 0) == 1,
      bmi: (map['bmi'] as num).toDouble(),
      bmrKcal: (map['bmr_kcal'] as num).toDouble(),
      tdeeKcal: (map['tdee_kcal'] as num).toDouble(),
      framinghamRiskPercent: (map['framingham_risk_percent'] as num).toDouble(),
      riskTier: CardioRiskTier.fromCode(map['risk_tier'] as String? ?? 'LOW'),
    );
  }

  CardioMetabolicModel copyWith({
    String? id,
    DateTime? timestamp,
    int? age,
    BiologicalSex? biologicalSex,
    double? heightCm,
    double? weightKg,
    ActivityLevel? activityLevel,
    int? systolicBp,
    double? totalCholesterol,
    double? hdlCholesterol,
    bool? isSmoker,
    bool? hasDiabetes,
    bool? onBpTreatment,
    double? bmi,
    double? bmrKcal,
    double? tdeeKcal,
    double? framinghamRiskPercent,
    CardioRiskTier? riskTier,
  }) {
    return CardioMetabolicModel(
      id: id ?? this.id,
      timestamp: timestamp ?? this.timestamp,
      age: age ?? this.age,
      biologicalSex: biologicalSex ?? this.biologicalSex,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      activityLevel: activityLevel ?? this.activityLevel,
      systolicBp: systolicBp ?? this.systolicBp,
      totalCholesterol: totalCholesterol ?? this.totalCholesterol,
      hdlCholesterol: hdlCholesterol ?? this.hdlCholesterol,
      isSmoker: isSmoker ?? this.isSmoker,
      hasDiabetes: hasDiabetes ?? this.hasDiabetes,
      onBpTreatment: onBpTreatment ?? this.onBpTreatment,
      bmi: bmi ?? this.bmi,
      bmrKcal: bmrKcal ?? this.bmrKcal,
      tdeeKcal: tdeeKcal ?? this.tdeeKcal,
      framinghamRiskPercent:
          framinghamRiskPercent ?? this.framinghamRiskPercent,
      riskTier: riskTier ?? this.riskTier,
    );
  }
}
