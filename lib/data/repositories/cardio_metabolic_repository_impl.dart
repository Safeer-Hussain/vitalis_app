import 'package:sqflite/sqflite.dart';

import '../../core/database/app_database.dart';
import '../../domain/repositories/cardio_metabolic_repository.dart';
import '../../domain/repositories/lab_repository.dart';
import '../../domain/repositories/prescription_repository.dart';
import '../../domain/repositories/vitals_repository.dart';
import '../models/biomarker_model.dart';
import '../models/cardio_metabolic_model.dart';

class CardioMetabolicRepositoryImpl implements CardioMetabolicRepository {
  final VitalsRepository _vitalsRepository;
  final LabRepository _labRepository;
  final PrescriptionRepository _prescriptionRepository;

  CardioMetabolicRepositoryImpl(
    this._vitalsRepository,
    this._labRepository,
    this._prescriptionRepository,
  );

  Future<Database> get _db => AppDatabase.instance;

  @override
  Future<List<CardioMetabolicModel>> getAssessmentHistory() async {
    final db = await _db;
    final maps = await db.query(
      'cardio_metabolic_assessments',
      orderBy: 'timestamp DESC',
    );
    return maps.map((m) => CardioMetabolicModel.fromMap(m)).toList();
  }

  @override
  Future<void> saveAssessment(CardioMetabolicModel assessment) async {
    final db = await _db;
    await db.insert(
      'cardio_metabolic_assessments',
      assessment.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteAssessment(String id) async {
    final db = await _db;
    await db.delete(
      'cardio_metabolic_assessments',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<ClinicalBaselineInputs> resolveClinicalBaseline() async {
    final vitals = await _vitalsRepository.getHistoricalVitals(limit: 14);
    final labs = await _labRepository.getLabReports();
    final prescriptions = await _prescriptionRepository.getPrescriptions();

    // Latest Systolic BP
    int systolicBp = 120;
    for (final reading in vitals) {
      if (reading.systolic != null && reading.systolic! > 0) {
        systolicBp = reading.systolic!;
        break;
      }
    }

    // Latest Lipids from Diagnostic Vault
    double totalCholesterol = 168.0;
    double hdlCholesterol = 62.0;
    bool hasDiabetesIndicator = false;

    final allBiomarkers = labs.expand((r) => r.biomarkers).toList();
    BiomarkerModel? findAnalyte(List<String> codes) {
      for (final bm in allBiomarkers) {
        final codeUpper = bm.code.toUpperCase();
        final nameUpper = bm.name.toUpperCase();
        if (codes.any((c) => codeUpper.contains(c) || nameUpper.contains(c))) {
          return bm;
        }
      }
      return null;
    }

    final tcBm = findAnalyte(['CHOL', '2093-3', 'TOTAL CHOLESTEROL']);
    if (tcBm != null && tcBm.code != 'HDL' && tcBm.code != 'LDL') {
      totalCholesterol = tcBm.value;
    } else {
      for (final bm in allBiomarkers) {
        if (bm.code.toUpperCase() == 'CHOL' ||
            bm.name.toUpperCase().contains('TOTAL CHOLESTEROL')) {
          totalCholesterol = bm.value;
          break;
        }
      }
    }

    final hdlBm = findAnalyte(['HDL', '2085-9']);
    if (hdlBm != null) {
      hdlCholesterol = hdlBm.value;
    }

    final hba1cBm = findAnalyte(['HBA1C']);
    if (hba1cBm != null && hba1cBm.value >= 6.5) {
      hasDiabetesIndicator = true;
    }

    // Antihypertensive & Glycemic Medication Detection
    const antihypertensiveAgents = [
      'lisinopril',
      'amlodipine',
      'losartan',
      'valsartan',
      'metoprolol',
      'hydrochlorothiazide',
    ];
    const glycemicAgents = ['metformin', 'insulin', 'empagliflozin'];

    final onBpTreatment = prescriptions.any(
      (rx) => antihypertensiveAgents.any(
        (agent) => rx.medicationName.toLowerCase().contains(agent),
      ),
    );

    if (prescriptions.any(
      (rx) => glycemicAgents.any(
        (agent) => rx.medicationName.toLowerCase().contains(agent),
      ),
    )) {
      hasDiabetesIndicator = true;
    }

    return ClinicalBaselineInputs(
      systolicBp: systolicBp,
      totalCholesterol: totalCholesterol,
      hdlCholesterol: hdlCholesterol,
      onBpTreatment: onBpTreatment,
      hasDiabetesIndicator: hasDiabetesIndicator,
      syncedSourceSummary:
          'Synced EHR: SBP $systolicBp mmHg, TC ${totalCholesterol.round()} / HDL ${hdlCholesterol.round()} mg/dL${onBpTreatment ? ", Active Antihypertensive Rx" : ""}',
    );
  }
}
