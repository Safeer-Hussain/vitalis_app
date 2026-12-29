enum AllergySeverity {
  mild('MILD', 'Mild', 1, 'Localized or self-limited hypersensitivity.'),
  moderate(
    'MODERATE',
    'Moderate',
    2,
    'Systemic symptoms warranting clinical review before exposure.',
  ),
  anaphylaxis(
    'ANAPHYLAXIS',
    'Anaphylaxis',
    3,
    'Life-threatening IgE-mediated reaction. Strict avoidance and epinephrine required.',
  );

  final String code;
  final String label;
  final int rank;
  final String guidance;

  const AllergySeverity(this.code, this.label, this.rank, this.guidance);

  static AllergySeverity fromCode(String code) {
    return AllergySeverity.values.firstWhere(
      (s) => s.code == code.toUpperCase(),
      orElse: () => AllergySeverity.mild,
    );
  }
}

class StructuredAllergyModel {
  final String id;
  final String allergenName;
  final String snomedCode;
  final String category; // 'MEDICATION', 'FOOD', 'ENVIRONMENTAL', 'BIOLOGIC'
  final AllergySeverity severity;
  final String reactionManifestation;
  final DateTime? onsetDate;
  final String clinicalStatus; // 'ACTIVE', 'RESOLVED', 'UNCONFIRMED'
  final bool requiresEpinephrine;
  final List<String> crossReactivityTokens;
  final String clinicalNotes;

  const StructuredAllergyModel({
    required this.id,
    required this.allergenName,
    required this.snomedCode,
    required this.category,
    required this.severity,
    required this.reactionManifestation,
    this.onsetDate,
    this.clinicalStatus = 'ACTIVE',
    this.requiresEpinephrine = false,
    this.crossReactivityTokens = const [],
    this.clinicalNotes = '',
  });

  bool get isActive => clinicalStatus.toUpperCase() == 'ACTIVE';

  List<String> get matchTerms {
    final terms = <String>{
      allergenName.toLowerCase().trim(),
      ...crossReactivityTokens
          .map((t) => t.toLowerCase().trim())
          .where((t) => t.isNotEmpty),
    };
    return terms.toList();
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'allergen_name': allergenName,
      'snomed_code': snomedCode,
      'category': category,
      'severity': severity.code,
      'reaction_manifestation': reactionManifestation,
      'onset_date': onsetDate?.millisecondsSinceEpoch,
      'clinical_status': clinicalStatus,
      'requires_epinephrine': requiresEpinephrine ? 1 : 0,
      'cross_reactivity_tokens': crossReactivityTokens.join(','),
      'clinical_notes': clinicalNotes,
    };
  }

  factory StructuredAllergyModel.fromMap(Map<String, dynamic> map) {
    final tokensRaw = map['cross_reactivity_tokens'] as String? ?? '';
    final tokens = tokensRaw
        .split(',')
        .map((e) => e.trim().toLowerCase())
        .where((e) => e.isNotEmpty)
        .toList();

    return StructuredAllergyModel(
      id: map['id'] as String,
      allergenName: map['allergen_name'] as String,
      snomedCode: map['snomed_code'] as String,
      category: map['category'] as String? ?? 'MEDICATION',
      severity: AllergySeverity.fromCode(map['severity'] as String? ?? 'MILD'),
      reactionManifestation:
          map['reaction_manifestation'] as String? ?? 'Unspecified reaction',
      onsetDate: map['onset_date'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['onset_date'] as int)
          : null,
      clinicalStatus: map['clinical_status'] as String? ?? 'ACTIVE',
      requiresEpinephrine: (map['requires_epinephrine'] as int? ?? 0) == 1,
      crossReactivityTokens: tokens,
      clinicalNotes: map['clinical_notes'] as String? ?? '',
    );
  }

  StructuredAllergyModel copyWith({
    String? id,
    String? allergenName,
    String? snomedCode,
    String? category,
    AllergySeverity? severity,
    String? reactionManifestation,
    DateTime? onsetDate,
    String? clinicalStatus,
    bool? requiresEpinephrine,
    List<String>? crossReactivityTokens,
    String? clinicalNotes,
  }) {
    return StructuredAllergyModel(
      id: id ?? this.id,
      allergenName: allergenName ?? this.allergenName,
      snomedCode: snomedCode ?? this.snomedCode,
      category: category ?? this.category,
      severity: severity ?? this.severity,
      reactionManifestation:
          reactionManifestation ?? this.reactionManifestation,
      onsetDate: onsetDate ?? this.onsetDate,
      clinicalStatus: clinicalStatus ?? this.clinicalStatus,
      requiresEpinephrine: requiresEpinephrine ?? this.requiresEpinephrine,
      crossReactivityTokens:
          crossReactivityTokens ?? this.crossReactivityTokens,
      clinicalNotes: clinicalNotes ?? this.clinicalNotes,
    );
  }
}
