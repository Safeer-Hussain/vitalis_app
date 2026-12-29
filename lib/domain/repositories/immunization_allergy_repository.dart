import '../../data/models/immunization_record_model.dart';
import '../../data/models/structured_allergy_model.dart';

abstract class ImmunizationAllergyRepository {
  Future<List<ImmunizationRecordModel>> getImmunizations();
  Future<void> saveImmunization(ImmunizationRecordModel record);
  Future<void> deleteImmunization(String id);

  Future<List<StructuredAllergyModel>> getAllergies();
  Future<void> saveAllergy(StructuredAllergyModel allergy);
  Future<void> updateAllergyStatus(String id, String clinicalStatus);
  Future<void> deleteAllergy(String id);
}
