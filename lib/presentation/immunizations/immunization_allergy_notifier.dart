import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/di/injection_container.dart';
import '../../data/models/immunization_record_model.dart';
import '../../data/models/structured_allergy_model.dart';
import '../../domain/repositories/immunization_allergy_repository.dart';

class ImmunizationAllergyState {
  final bool isLoading;
  final int selectedTab; // 0 = Immunizations, 1 = Structured Allergies
  final List<ImmunizationRecordModel> immunizations;
  final List<StructuredAllergyModel> allergies;
  final String searchQuery;
  final AllergySeverity? selectedSeverityFilter;
  final bool onlyBoostersDue;
  final String? selectedImmunizationId;
  final String? selectedAllergyId;
  final String? errorMessage;

  const ImmunizationAllergyState({
    this.isLoading = false,
    this.selectedTab = 0,
    this.immunizations = const [],
    this.allergies = const [],
    this.searchQuery = '',
    this.selectedSeverityFilter,
    this.onlyBoostersDue = false,
    this.selectedImmunizationId,
    this.selectedAllergyId,
    this.errorMessage,
  });

  List<ImmunizationRecordModel> get filteredImmunizations {
    final query = searchQuery.trim().toLowerCase();
    return immunizations.where((rec) {
      if (onlyBoostersDue && !rec.isBoosterDueSoon) return false;
      if (query.isEmpty) return true;
      return rec.vaccineName.toLowerCase().contains(query) ||
          rec.cvxCode.toLowerCase().contains(query) ||
          rec.lotNumber.toLowerCase().contains(query) ||
          rec.manufacturer.toLowerCase().contains(query);
    }).toList();
  }

  List<StructuredAllergyModel> get filteredAllergies {
    final query = searchQuery.trim().toLowerCase();
    return allergies.where((alg) {
      if (selectedSeverityFilter != null &&
          alg.severity != selectedSeverityFilter) {
        return false;
      }
      if (query.isEmpty) return true;
      return alg.allergenName.toLowerCase().contains(query) ||
          alg.snomedCode.toLowerCase().contains(query) ||
          alg.category.toLowerCase().contains(query) ||
          alg.reactionManifestation.toLowerCase().contains(query);
    }).toList();
  }

  int get dueBoostersCount =>
      immunizations.where((rec) => rec.isBoosterDueSoon).length;

  int get activeAllergiesCount => allergies.where((a) => a.isActive).length;

  int get anaphylaxisCount => allergies
      .where((a) => a.isActive && a.severity == AllergySeverity.anaphylaxis)
      .length;

  ImmunizationRecordModel? get selectedImmunization {
    final list = filteredImmunizations;
    if (list.isEmpty) return null;
    if (selectedImmunizationId != null) {
      for (final item in list) {
        if (item.id == selectedImmunizationId) return item;
      }
    }
    return list.first;
  }

  StructuredAllergyModel? get selectedAllergy {
    final list = filteredAllergies;
    if (list.isEmpty) return null;
    if (selectedAllergyId != null) {
      for (final item in list) {
        if (item.id == selectedAllergyId) return item;
      }
    }
    return list.first;
  }

  ImmunizationAllergyState copyWith({
    bool? isLoading,
    int? selectedTab,
    List<ImmunizationRecordModel>? immunizations,
    List<StructuredAllergyModel>? allergies,
    String? searchQuery,
    AllergySeverity? selectedSeverityFilter,
    bool clearSeverityFilter = false,
    bool? onlyBoostersDue,
    String? selectedImmunizationId,
    bool clearSelectedImmunization = false,
    String? selectedAllergyId,
    bool clearSelectedAllergy = false,
    String? errorMessage,
  }) {
    return ImmunizationAllergyState(
      isLoading: isLoading ?? this.isLoading,
      selectedTab: selectedTab ?? this.selectedTab,
      immunizations: immunizations ?? this.immunizations,
      allergies: allergies ?? this.allergies,
      searchQuery: searchQuery ?? this.searchQuery,
      selectedSeverityFilter: clearSeverityFilter
          ? null
          : (selectedSeverityFilter ?? this.selectedSeverityFilter),
      onlyBoostersDue: onlyBoostersDue ?? this.onlyBoostersDue,
      selectedImmunizationId: clearSelectedImmunization
          ? null
          : (selectedImmunizationId ?? this.selectedImmunizationId),
      selectedAllergyId: clearSelectedAllergy
          ? null
          : (selectedAllergyId ?? this.selectedAllergyId),
      errorMessage: errorMessage,
    );
  }
}

class ImmunizationAllergyNotifier extends Notifier<ImmunizationAllergyState> {
  late final ImmunizationAllergyRepository _repository;

  @override
  ImmunizationAllergyState build() {
    _repository = sl<ImmunizationAllergyRepository>();
    Future.microtask(loadLedger);
    return const ImmunizationAllergyState(isLoading: true);
  }

  Future<void> loadLedger() async {
    state = state.copyWith(isLoading: true);
    try {
      final immunizations = await _repository.getImmunizations();
      final allergies = await _repository.getAllergies();
      state = state.copyWith(
        isLoading: false,
        immunizations: immunizations,
        allergies: allergies,
        selectedImmunizationId:
            state.selectedImmunizationId ??
            (immunizations.isNotEmpty ? immunizations.first.id : null),
        selectedAllergyId:
            state.selectedAllergyId ??
            (allergies.isNotEmpty ? allergies.first.id : null),
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  void setTab(int tabIndex) {
    state = state.copyWith(selectedTab: tabIndex);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setSeverityFilter(AllergySeverity? severity) {
    if (severity == null) {
      state = state.copyWith(clearSeverityFilter: true);
    } else {
      state = state.copyWith(selectedSeverityFilter: severity);
    }
  }

  void toggleBoostersDueOnly(bool value) {
    state = state.copyWith(onlyBoostersDue: value);
  }

  void selectImmunization(String id) {
    state = state.copyWith(selectedImmunizationId: id);
  }

  void selectAllergy(String id) {
    state = state.copyWith(selectedAllergyId: id);
  }

  Future<ImmunizationRecordModel> addImmunization({
    required String vaccineName,
    required String cvxCode,
    required String doseSeries,
    required int doseNumber,
    required int totalDosesInSeries,
    required String lotNumber,
    required String manufacturer,
    required String administrationSite,
    required DateTime administeredDate,
    DateTime? nextBoosterDate,
    required String providerName,
    required String verificationStatus,
    String clinicalNotes = '',
  }) async {
    const uuid = Uuid();
    final record = ImmunizationRecordModel(
      id: 'imm_${uuid.v4().substring(0, 8)}',
      vaccineName: vaccineName.trim(),
      cvxCode: cvxCode.trim(),
      doseSeries: doseSeries.trim(),
      doseNumber: doseNumber,
      totalDosesInSeries: totalDosesInSeries,
      lotNumber: lotNumber.trim().toUpperCase(),
      manufacturer: manufacturer.trim(),
      administrationSite: administrationSite.trim(),
      administeredDate: administeredDate,
      nextBoosterDate: nextBoosterDate,
      providerName: providerName.trim(),
      verificationStatus: verificationStatus,
      clinicalNotes: clinicalNotes.trim(),
    );

    await _repository.saveImmunization(record);
    state = state.copyWith(
      immunizations: [record, ...state.immunizations],
      selectedImmunizationId: record.id,
    );
    return record;
  }

  Future<void> deleteImmunization(String id) async {
    await _repository.deleteImmunization(id);
    final updated = state.immunizations.where((r) => r.id != id).toList();
    state = state.copyWith(
      immunizations: updated,
      clearSelectedImmunization: state.selectedImmunizationId == id,
    );
  }

  Future<StructuredAllergyModel> addAllergy({
    required String allergenName,
    required String snomedCode,
    required String category,
    required AllergySeverity severity,
    required String reactionManifestation,
    DateTime? onsetDate,
    String clinicalStatus = 'ACTIVE',
    required bool requiresEpinephrine,
    List<String> crossReactivityTokens = const [],
    String clinicalNotes = '',
  }) async {
    const uuid = Uuid();
    final allergy = StructuredAllergyModel(
      id: 'alg_${uuid.v4().substring(0, 8)}',
      allergenName: allergenName.trim(),
      snomedCode: snomedCode.trim(),
      category: category.toUpperCase(),
      severity: severity,
      reactionManifestation: reactionManifestation.trim(),
      onsetDate: onsetDate,
      clinicalStatus: clinicalStatus.toUpperCase(),
      requiresEpinephrine: requiresEpinephrine,
      crossReactivityTokens: crossReactivityTokens
          .map((t) => t.trim().toLowerCase())
          .where((t) => t.isNotEmpty)
          .toList(),
      clinicalNotes: clinicalNotes.trim(),
    );

    await _repository.saveAllergy(allergy);
    final updated = [allergy, ...state.allergies]
      ..sort((a, b) {
        final rankCompare = b.severity.rank.compareTo(a.severity.rank);
        if (rankCompare != 0) return rankCompare;
        return a.allergenName.compareTo(b.allergenName);
      });
    state = state.copyWith(allergies: updated, selectedAllergyId: allergy.id);
    return allergy;
  }

  Future<void> updateAllergyStatus(String id, String clinicalStatus) async {
    await _repository.updateAllergyStatus(id, clinicalStatus);
    final updated = state.allergies.map((item) {
      if (item.id == id) {
        return item.copyWith(clinicalStatus: clinicalStatus.toUpperCase());
      }
      return item;
    }).toList();
    state = state.copyWith(allergies: updated);
  }

  Future<void> deleteAllergy(String id) async {
    await _repository.deleteAllergy(id);
    final updated = state.allergies.where((a) => a.id != id).toList();
    state = state.copyWith(
      allergies: updated,
      clearSelectedAllergy: state.selectedAllergyId == id,
    );
  }
}

final immunizationAllergyNotifierProvider =
    NotifierProvider<ImmunizationAllergyNotifier, ImmunizationAllergyState>(
      () => ImmunizationAllergyNotifier(),
    );
