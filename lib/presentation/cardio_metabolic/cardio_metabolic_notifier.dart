import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/clinical/cardio_metabolic_calculator.dart';
import '../../core/di/injection_container.dart';
import '../../data/models/cardio_metabolic_model.dart';
import '../../domain/repositories/cardio_metabolic_repository.dart';

class CardioMetabolicState {
  final bool isLoading;
  final List<CardioMetabolicModel> history;
  final ClinicalBaselineInputs? syncedBaseline;
  final CardioMetabolicCalculationResult? latestEvaluation;
  final String? errorMessage;

  const CardioMetabolicState({
    this.isLoading = false,
    this.history = const [],
    this.syncedBaseline,
    this.latestEvaluation,
    this.errorMessage,
  });

  CardioMetabolicModel? get latestAssessment =>
      history.isNotEmpty ? history.first : null;

  CardioMetabolicState copyWith({
    bool? isLoading,
    List<CardioMetabolicModel>? history,
    ClinicalBaselineInputs? syncedBaseline,
    CardioMetabolicCalculationResult? latestEvaluation,
    String? errorMessage,
  }) {
    return CardioMetabolicState(
      isLoading: isLoading ?? this.isLoading,
      history: history ?? this.history,
      syncedBaseline: syncedBaseline ?? this.syncedBaseline,
      latestEvaluation: latestEvaluation ?? this.latestEvaluation,
      errorMessage: errorMessage,
    );
  }
}

class CardioMetabolicNotifier extends Notifier<CardioMetabolicState> {
  late final CardioMetabolicRepository _repository;
  late final CardioMetabolicCalculator _calculator;

  @override
  CardioMetabolicState build() {
    _repository = sl<CardioMetabolicRepository>();
    _calculator = sl<CardioMetabolicCalculator>();
    Future.microtask(_loadInitial);
    return const CardioMetabolicState(isLoading: true);
  }

  Future<void> _loadInitial() async {
    state = state.copyWith(isLoading: true);
    try {
      final history = await _repository.getAssessmentHistory();
      final baseline = await _repository.resolveClinicalBaseline();

      CardioMetabolicCalculationResult? evalResult;
      if (history.isNotEmpty) {
        final latest = history.first;
        evalResult = _calculator.evaluate(
          age: latest.age,
          sex: latest.biologicalSex,
          heightCm: latest.heightCm,
          weightKg: latest.weightKg,
          activityLevel: latest.activityLevel,
          systolicBp: latest.systolicBp,
          totalCholesterolMgDl: latest.totalCholesterol,
          hdlCholesterolMgDl: latest.hdlCholesterol,
          isSmoker: latest.isSmoker,
          hasDiabetes: latest.hasDiabetes,
          onBpTreatment: latest.onBpTreatment,
        );
      }

      state = state.copyWith(
        isLoading: false,
        history: history,
        syncedBaseline: baseline,
        latestEvaluation: evalResult,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> refresh() async {
    await _loadInitial();
  }

  Future<ClinicalBaselineInputs> syncFromLiveClinicalRecords() async {
    final baseline = await _repository.resolveClinicalBaseline();
    state = state.copyWith(syncedBaseline: baseline);
    return baseline;
  }

  Future<CardioMetabolicModel> computeAndSaveAssessment({
    required int age,
    required BiologicalSex biologicalSex,
    required double heightCm,
    required double weightKg,
    required ActivityLevel activityLevel,
    required int systolicBp,
    required double totalCholesterol,
    required double hdlCholesterol,
    required bool isSmoker,
    required bool hasDiabetes,
    required bool onBpTreatment,
  }) async {
    final evalResult = _calculator.evaluate(
      age: age,
      sex: biologicalSex,
      heightCm: heightCm,
      weightKg: weightKg,
      activityLevel: activityLevel,
      systolicBp: systolicBp,
      totalCholesterolMgDl: totalCholesterol,
      hdlCholesterolMgDl: hdlCholesterol,
      isSmoker: isSmoker,
      hasDiabetes: hasDiabetes,
      onBpTreatment: onBpTreatment,
    );

    const uuid = Uuid();
    final record = CardioMetabolicModel(
      id: 'cm_${uuid.v4().substring(0, 8)}',
      timestamp: DateTime.now(),
      age: age,
      biologicalSex: biologicalSex,
      heightCm: heightCm,
      weightKg: weightKg,
      activityLevel: activityLevel,
      systolicBp: systolicBp,
      totalCholesterol: totalCholesterol,
      hdlCholesterol: hdlCholesterol,
      isSmoker: isSmoker,
      hasDiabetes: hasDiabetes,
      onBpTreatment: onBpTreatment,
      bmi: evalResult.bmi,
      bmrKcal: evalResult.bmrKcal,
      tdeeKcal: evalResult.tdeeKcal,
      framinghamRiskPercent: evalResult.framinghamRiskPercent,
      riskTier: evalResult.riskTier,
    );

    await _repository.saveAssessment(record);
    state = state.copyWith(
      history: [record, ...state.history],
      latestEvaluation: evalResult,
    );
    return record;
  }

  Future<void> deleteAssessment(String id) async {
    await _repository.deleteAssessment(id);
    final updated = state.history.where((item) => item.id != id).toList();
    state = state.copyWith(history: updated);
  }
}

final cardioMetabolicNotifierProvider =
    NotifierProvider<CardioMetabolicNotifier, CardioMetabolicState>(() {
      return CardioMetabolicNotifier();
    });
