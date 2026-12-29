class ImmunizationRecordModel {
  final String id;
  final String vaccineName;
  final String cvxCode;
  final String doseSeries;
  final int doseNumber;
  final int totalDosesInSeries;
  final String lotNumber;
  final String manufacturer;
  final String administrationSite;
  final DateTime administeredDate;
  final DateTime? nextBoosterDate;
  final String providerName;
  final String verificationStatus; // 'VERIFIED', 'PATIENT_REPORTED'
  final String clinicalNotes;

  const ImmunizationRecordModel({
    required this.id,
    required this.vaccineName,
    required this.cvxCode,
    required this.doseSeries,
    required this.doseNumber,
    required this.totalDosesInSeries,
    required this.lotNumber,
    required this.manufacturer,
    required this.administrationSite,
    required this.administeredDate,
    this.nextBoosterDate,
    required this.providerName,
    this.verificationStatus = 'VERIFIED',
    this.clinicalNotes = '',
  });

  bool get isSeriesComplete => doseNumber >= totalDosesInSeries;

  bool get isBoosterDueSoon {
    if (nextBoosterDate == null) return false;
    final daysRemaining = nextBoosterDate!.difference(DateTime.now()).inDays;
    return daysRemaining <= 60;
  }

  bool get isBoosterOverdue {
    if (nextBoosterDate == null) return false;
    return nextBoosterDate!.isBefore(DateTime.now());
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'vaccine_name': vaccineName,
      'cvx_code': cvxCode,
      'dose_series': doseSeries,
      'dose_number': doseNumber,
      'total_doses_in_series': totalDosesInSeries,
      'lot_number': lotNumber,
      'manufacturer': manufacturer,
      'administration_site': administrationSite,
      'administered_date': administeredDate.millisecondsSinceEpoch,
      'next_booster_date': nextBoosterDate?.millisecondsSinceEpoch,
      'provider_name': providerName,
      'verification_status': verificationStatus,
      'clinical_notes': clinicalNotes,
    };
  }

  factory ImmunizationRecordModel.fromMap(Map<String, dynamic> map) {
    return ImmunizationRecordModel(
      id: map['id'] as String,
      vaccineName: map['vaccine_name'] as String,
      cvxCode: map['cvx_code'] as String,
      doseSeries: map['dose_series'] as String? ?? 'Single Dose',
      doseNumber: map['dose_number'] as int? ?? 1,
      totalDosesInSeries: map['total_doses_in_series'] as int? ?? 1,
      lotNumber: map['lot_number'] as String? ?? 'N/A',
      manufacturer: map['manufacturer'] as String? ?? 'Unknown',
      administrationSite:
          map['administration_site'] as String? ?? 'Left Deltoid IM',
      administeredDate: DateTime.fromMillisecondsSinceEpoch(
        map['administered_date'] as int,
      ),
      nextBoosterDate: map['next_booster_date'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['next_booster_date'] as int)
          : null,
      providerName: map['provider_name'] as String? ?? 'Vitalis Clinic',
      verificationStatus: map['verification_status'] as String? ?? 'VERIFIED',
      clinicalNotes: map['clinical_notes'] as String? ?? '',
    );
  }

  ImmunizationRecordModel copyWith({
    String? id,
    String? vaccineName,
    String? cvxCode,
    String? doseSeries,
    int? doseNumber,
    int? totalDosesInSeries,
    String? lotNumber,
    String? manufacturer,
    String? administrationSite,
    DateTime? administeredDate,
    DateTime? nextBoosterDate,
    String? providerName,
    String? verificationStatus,
    String? clinicalNotes,
  }) {
    return ImmunizationRecordModel(
      id: id ?? this.id,
      vaccineName: vaccineName ?? this.vaccineName,
      cvxCode: cvxCode ?? this.cvxCode,
      doseSeries: doseSeries ?? this.doseSeries,
      doseNumber: doseNumber ?? this.doseNumber,
      totalDosesInSeries: totalDosesInSeries ?? this.totalDosesInSeries,
      lotNumber: lotNumber ?? this.lotNumber,
      manufacturer: manufacturer ?? this.manufacturer,
      administrationSite: administrationSite ?? this.administrationSite,
      administeredDate: administeredDate ?? this.administeredDate,
      nextBoosterDate: nextBoosterDate ?? this.nextBoosterDate,
      providerName: providerName ?? this.providerName,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      clinicalNotes: clinicalNotes ?? this.clinicalNotes,
    );
  }
}
