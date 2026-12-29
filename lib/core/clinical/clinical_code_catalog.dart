class VaccineCodeTemplate {
  final String name;
  final String cvxCode;
  final String defaultManufacturer;
  final int defaultTotalDoses;
  final String defaultSeriesLabel;

  const VaccineCodeTemplate({
    required this.name,
    required this.cvxCode,
    required this.defaultManufacturer,
    required this.defaultTotalDoses,
    required this.defaultSeriesLabel,
  });
}

class AllergenCodeTemplate {
  final String name;
  final String snomedCode;
  final String defaultCategory;
  final List<String> crossReactivityTokens;

  const AllergenCodeTemplate({
    required this.name,
    required this.snomedCode,
    required this.defaultCategory,
    required this.crossReactivityTokens,
  });
}

/// Deterministic clinical coding catalog providing CDC CVX vaccine identifiers
/// and SNOMED CT allergen identifiers for offline EHR interoperability.
class ClinicalCodeCatalog {
  ClinicalCodeCatalog._();

  static const List<VaccineCodeTemplate> vaccines = [
    VaccineCodeTemplate(
      name: 'COVID-19 mRNA (Moderna Spikevax)',
      cvxCode: '207',
      defaultManufacturer: 'ModernaTX, Inc.',
      defaultTotalDoses: 2,
      defaultSeriesLabel: 'Updated Booster',
    ),
    VaccineCodeTemplate(
      name: 'Influenza, Seasonal Quadrivalent (IIV4)',
      cvxCode: '141',
      defaultManufacturer: 'Sanofi Pasteur',
      defaultTotalDoses: 1,
      defaultSeriesLabel: 'Annual Dose',
    ),
    VaccineCodeTemplate(
      name: 'Tdap (Tetanus, Diphtheria, Pertussis)',
      cvxCode: '115',
      defaultManufacturer: 'GlaxoSmithKline',
      defaultTotalDoses: 1,
      defaultSeriesLabel: '10-Year Booster',
    ),
    VaccineCodeTemplate(
      name: 'Hepatitis B, Recombinant (Engerix-B)',
      cvxCode: '43',
      defaultManufacturer: 'GlaxoSmithKline',
      defaultTotalDoses: 3,
      defaultSeriesLabel: 'Primary Series',
    ),
    VaccineCodeTemplate(
      name: 'Herpes Zoster Recombinant (Shingrix)',
      cvxCode: '187',
      defaultManufacturer: 'GlaxoSmithKline',
      defaultTotalDoses: 2,
      defaultSeriesLabel: 'Two-Dose Series',
    ),
    VaccineCodeTemplate(
      name: 'Pneumococcal 20-Valent (PCV20)',
      cvxCode: '216',
      defaultManufacturer: 'Pfizer Inc.',
      defaultTotalDoses: 1,
      defaultSeriesLabel: 'Single Adult Dose',
    ),
    VaccineCodeTemplate(
      name: 'MMR (Measles, Mumps, Rubella)',
      cvxCode: '03',
      defaultManufacturer: 'Merck & Co.',
      defaultTotalDoses: 2,
      defaultSeriesLabel: 'Primary Series',
    ),
  ];

  static const List<AllergenCodeTemplate> allergens = [
    AllergenCodeTemplate(
      name: 'Penicillin',
      snomedCode: '764146007',
      defaultCategory: 'MEDICATION',
      crossReactivityTokens: [
        'penicillin',
        'amoxicillin',
        'ampicillin',
        'piperacillin',
        'augmentin',
      ],
    ),
    AllergenCodeTemplate(
      name: 'Shellfish (Crustacean)',
      snomedCode: '735029006',
      defaultCategory: 'FOOD',
      crossReactivityTokens: [
        'shellfish',
        'shrimp',
        'crab',
        'lobster',
        'prawn',
      ],
    ),
    AllergenCodeTemplate(
      name: 'Aspirin / NSAIDs',
      snomedCode: '387458008',
      defaultCategory: 'MEDICATION',
      crossReactivityTokens: [
        'aspirin',
        'ibuprofen',
        'naproxen',
        'nsaid',
        'ketorolac',
      ],
    ),
    AllergenCodeTemplate(
      name: 'Sulfonamide Antibiotics',
      snomedCode: '763875007',
      defaultCategory: 'MEDICATION',
      crossReactivityTokens: [
        'sulfa',
        'sulfonamide',
        'bactrim',
        'sulfamethoxazole',
      ],
    ),
    AllergenCodeTemplate(
      name: 'Peanuts',
      snomedCode: '91935009',
      defaultCategory: 'FOOD',
      crossReactivityTokens: ['peanut', 'peanuts', 'arachis'],
    ),
    AllergenCodeTemplate(
      name: 'Natural Rubber Latex',
      snomedCode: '111088007',
      defaultCategory: 'ENVIRONMENTAL',
      crossReactivityTokens: ['latex', 'rubber gloves'],
    ),
    AllergenCodeTemplate(
      name: 'Iodinated Radiocontrast',
      snomedCode: '697995005',
      defaultCategory: 'BIOLOGIC',
      crossReactivityTokens: ['contrast', 'iodinated', 'radiocontrast', 'dye'],
    ),
  ];
}
