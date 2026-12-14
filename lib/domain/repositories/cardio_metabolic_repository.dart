import '../../data/models/cardio_metabolic_model.dart';

abstract class CardioMetabolicRepository {
  Future<List<CardioMetabolicModel>> getAssessmentHistory();
  Future<void> saveAssessment(CardioMetabolicModel assessment);
  Future<void> deleteAssessment(String id);
  Future<ClinicalBaselineInputs> resolveClinicalBaseline();
}
