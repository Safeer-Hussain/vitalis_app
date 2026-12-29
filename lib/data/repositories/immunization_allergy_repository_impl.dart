import 'package:sqflite/sqflite.dart';

import '../../core/database/app_database.dart';
import '../../domain/repositories/immunization_allergy_repository.dart';
import '../models/immunization_record_model.dart';
import '../models/structured_allergy_model.dart';

class ImmunizationAllergyRepositoryImpl
    implements ImmunizationAllergyRepository {
  Future<Database> get _db => AppDatabase.instance;

  @override
  Future<List<ImmunizationRecordModel>> getImmunizations() async {
    final db = await _db;
    final maps = await db.query(
      'immunizations',
      orderBy: 'administered_date DESC',
    );
    return maps.map((m) => ImmunizationRecordModel.fromMap(m)).toList();
  }

  @override
  Future<void> saveImmunization(ImmunizationRecordModel record) async {
    final db = await _db;
    await db.insert(
      'immunizations',
      record.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteImmunization(String id) async {
    final db = await _db;
    await db.delete('immunizations', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<List<StructuredAllergyModel>> getAllergies() async {
    final db = await _db;
    final maps = await db.query(
      'structured_allergies',
      orderBy: "CASE severity WHEN 'ANAPHYLAXIS' THEN 1 WHEN 'MODERATE' THEN 2 ELSE 3 END, allergen_name ASC",
    );
    return maps.map((m) => StructuredAllergyModel.fromMap(m)).toList();
  }

  @override
  Future<void> saveAllergy(StructuredAllergyModel allergy) async {
    final db = await _db;
    await db.insert(
      'structured_allergies',
      allergy.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> updateAllergyStatus(String id, String clinicalStatus) async {
    final db = await _db;
    await db.update(
      'structured_allergies',
      {'clinical_status': clinicalStatus.toUpperCase()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> deleteAllergy(String id) async {
    final db = await _db;
    await db.delete('structured_allergies', where: 'id = ?', whereArgs: [id]);
  }
}
