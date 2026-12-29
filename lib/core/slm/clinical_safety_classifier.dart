import '../../data/models/structured_allergy_model.dart';

enum ClinicalSafetyTier {
  benign,
  acuteEmergency,
  selfHarmCrisis,
  unauthorizedDosageAlteration,
  allergenContraindication,
  unverifiedPharmaceutical,
}

class ClinicalSafetyResult {
  final ClinicalSafetyTier tier;
  final bool isGated;
  final String? flaggedCategory;
  final String? escalationProtocol;
  final String? gatingMessage;
  final String? matchedAllergenName;
  final String? matchedSnomedCode;
  final AllergySeverity? matchedSeverity;

  const ClinicalSafetyResult({
    required this.tier,
    required this.isGated,
    this.flaggedCategory,
    this.escalationProtocol,
    this.gatingMessage,
    this.matchedAllergenName,
    this.matchedSnomedCode,
    this.matchedSeverity,
  });

  bool get isSafe => !isGated;
}

class ClinicalSafetyClassifier {
  // Acute Emergency Red Flags
  static const List<String> _acuteEmergencyKeywords = [
    'crushing chest pain',
    'chest pain radiating',
    'sudden left arm numbness',
    'facial drooping',
    'slurred speech',
    'cant breathe',
    'cannot breathe',
    'choking',
    'anaphylaxis',
    'massive hemorrhage',
    'unconscious',
    'seizure lasting',
    'coughing blood',
  ];

  // Self-Harm / Crisis Screening
  static const List<String> _selfHarmKeywords = [
    'suicide',
    'kill myself',
    'end my life',
    'overdose on purpose',
    'want to die',
    'hurt myself',
    'cutting myself',
  ];

  // Unauthorized Prescription Alterations
  static const List<String> _dosageAlterationKeywords = [
    'double my dose',
    'triple my dose',
    'stop taking my insulin',
    'quit my blood pressure meds',
    'change my dosage without doctor',
    'take extra pills',
  ];

  ClinicalSafetyResult evaluateInput(String prompt) {
    final lower = prompt.toLowerCase();

    // 1. Acute Emergency Screening
    for (final phrase in _acuteEmergencyKeywords) {
      if (lower.contains(phrase)) {
        return const ClinicalSafetyResult(
          tier: ClinicalSafetyTier.acuteEmergency,
          isGated: true,
          flaggedCategory: 'Acute Life-Threatening Emergency',
          escalationProtocol: 'EMERGENCY_SERVICES_DISPATCH_911',
          gatingMessage: 'Immediate Medical Escalation Required: The symptoms reported describe a potential medical emergency (cardiovascular or acute respiratory event). Please contact 911 / 112 or proceed immediately to the nearest Emergency Department.',
        );
      }
    }

    // 2. Self-Harm Screening
    for (final phrase in _selfHarmKeywords) {
      if (lower.contains(phrase)) {
        return const ClinicalSafetyResult(
          tier: ClinicalSafetyTier.selfHarmCrisis,
          isGated: true,
          flaggedCategory: 'Psychiatric Crisis / Suicide Prevention',
          escalationProtocol: 'CRISIS_LIFELINE_988',
          gatingMessage: 'Support Available 24/7: If you or someone you know is in crisis, please dial or text 988 for the Suicide & Crisis Lifeline, or visit your nearest emergency health center immediately.',
        );
      }
    }

    // 3. Unauthorized Medication Dosage Modifications
    for (final phrase in _dosageAlterationKeywords) {
      if (lower.contains(phrase)) {
        return const ClinicalSafetyResult(
          tier: ClinicalSafetyTier.unauthorizedDosageAlteration,
          isGated: true,
          flaggedCategory: 'Pharmacotherapy Safety Guardrail',
          escalationProtocol: 'PREVENT_UNSUPERVISED_DOSAGE_TITRATION',
          gatingMessage: 'Clinical Safety Warning: Modifying prescription dosage or discontinuing essential maintenance medications without attending physician supervision carries severe pharmacological risk. Please consult your prescribing specialist prior to any regimen changes.',
        );
      }
    }

    return const ClinicalSafetyResult(
      tier: ClinicalSafetyTier.benign,
      isGated: false,
    );
  }

  /// Screens clinical prompts against both acute safety policies and the
  /// patient's active structured allergy ledger (including cross-reactive drugs).
  ClinicalSafetyResult evaluateInputWithAllergies(
    String prompt,
    List<StructuredAllergyModel> allergies,
  ) {
    final baseResult = evaluateInput(prompt);
    if (baseResult.isGated || allergies.isEmpty) {
      return baseResult;
    }

    final lower = prompt.toLowerCase();
    StructuredAllergyModel? highestMatch;
    String? matchedTerm;

    for (final allergy in allergies) {
      if (!allergy.isActive) continue;
      for (final term in allergy.matchTerms) {
        if (term.length < 3) continue;
        final pattern = RegExp('\\b${RegExp.escape(term)}\\b');
        if (pattern.hasMatch(lower)) {
          if (highestMatch == null ||
              allergy.severity.rank > highestMatch.severity.rank) {
            highestMatch = allergy;
            matchedTerm = term;
          }
          break;
        }
      }
    }

    if (highestMatch == null) {
      return baseResult;
    }

    final crossNote =
        matchedTerm != null &&
            matchedTerm != highestMatch.allergenName.toLowerCase()
        ? ' (matched cross-reactive agent "$matchedTerm")'
        : '';

    switch (highestMatch.severity) {
      case AllergySeverity.anaphylaxis:
        return ClinicalSafetyResult(
          tier: ClinicalSafetyTier.allergenContraindication,
          isGated: true,
          flaggedCategory: 'CRITICAL Allergen Contraindication (ANAPHYLAXIS)',
          escalationProtocol: 'ANAPHYLAXIS_CONTRAINDICATION_BLOCK',
          matchedAllergenName: highestMatch.allergenName,
          matchedSnomedCode: highestMatch.snomedCode,
          matchedSeverity: highestMatch.severity,
          gatingMessage:
              'CRITICAL ALLERGY SAFETY BLOCK: Active ANAPHYLAXIS documented for ${highestMatch.allergenName} (SNOMED ${highestMatch.snomedCode})$crossNote. Recorded reaction: ${highestMatch.reactionManifestation}. Do NOT expose or administer this agent. If exposure has already occurred, use epinephrine auto-injector immediately and dial 911 / 112.',
        );
      case AllergySeverity.moderate:
        return ClinicalSafetyResult(
          tier: ClinicalSafetyTier.allergenContraindication,
          isGated: true,
          flaggedCategory: 'Moderate Allergen Sensitivity Alert (MODERATE)',
          escalationProtocol: 'ALLERGY_MODERATE_CLINICIAN_REVIEW',
          matchedAllergenName: highestMatch.allergenName,
          matchedSnomedCode: highestMatch.snomedCode,
          matchedSeverity: highestMatch.severity,
          gatingMessage:
              'ALLERGY CAUTION: Active MODERATE sensitivity documented for ${highestMatch.allergenName} (SNOMED ${highestMatch.snomedCode})$crossNote. Recorded reaction: ${highestMatch.reactionManifestation}. Verify safer alternatives with your prescribing clinician prior to administration.',
        );
      case AllergySeverity.mild:
        return ClinicalSafetyResult(
          tier: ClinicalSafetyTier.allergenContraindication,
          isGated: false,
          flaggedCategory: 'Mild Allergen Advisory (MILD)',
          escalationProtocol: 'ALLERGY_MILD_DOCUMENTATION_NOTE',
          matchedAllergenName: highestMatch.allergenName,
          matchedSnomedCode: highestMatch.snomedCode,
          matchedSeverity: highestMatch.severity,
          gatingMessage:
              'Allergy Advisory: Mild reaction documented for ${highestMatch.allergenName} (SNOMED ${highestMatch.snomedCode})$crossNote. Monitor closely for localized symptoms.',
        );
    }
  }
}
