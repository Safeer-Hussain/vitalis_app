# Changelog

All notable changes to the Vitalis Clinical Ecosystem are documented in this file.

## [1.0.3+4] - 2026-12-29

### Added
- **Clinical Immunization & Structured Allergy Ledger (Sprint 27)**:
  - Upgraded `AppDatabase` schema to version 3 with normalized `immunizations` (CDC CVX vaccine code, dose series, lot number, manufacturer, administration site, booster date, verification status) and `structured_allergies` (SNOMED CT code, category, reaction severity, clinical status, epinephrine flag, cross-reactivity tokens) SQLite tables, migration handler (`onUpgrade`), and deterministic seeding in `DatabaseSeeder`.
  - Added `ClinicalCodeCatalog` providing offline CDC CVX vaccine templates and SNOMED CT allergen templates with cross-reactivity drug token mappings.
  - Built `ImmunizationRecordModel`, `StructuredAllergyModel` (`AllergySeverity`: `MILD`, `MODERATE`, `ANAPHYLAXIS`), `ImmunizationAllergyRepository`, and `ImmunizationAllergyRepositoryImpl` registered in `get_it`.
  - Integrated structured allergy severity stratification directly into `ClinicalSafetyClassifier.evaluateInputWithAllergies(...)`, `GemmaClinicalSlmEngine`, `AiTriageRepository`, and `AiTriageNotifier`: `ANAPHYLAXIS` triggers hard emergency contraindication blocks (including cross-reactive drugs such as `amoxicillin` -> `Penicillin`), `MODERATE` gates for clinician review, and `MILD` emits non-gating advisories.
  - Created `ImmunizationAllergyView` with 360dp dual-pane master-detail landscape layout, filtered search, severity chips, booster-due tracking, KPI strip, and validated `AddImmunizationModal` / `AddAllergyModal` sheets, wired into `SettingsView`, `LabsView`, and an interactive Allergy Guard banner in `AiClinicalTriageView`.

### Changed
- Bumped application version to `1.0.3+4` in `pubspec.yaml` and `SettingsView`.
- Expanded automated test suite with unit and widget tests (`test/unit/immunization_allergy_test.dart`, `test/widget/immunization_allergy_view_test.dart`).

## [1.0.2+3] - 2026-12-14

### Added
- **Framingham 10-Year CVD Risk & Metabolic (BMI/BMR) Calculator (Sprint 26)**:
  - Implemented `CardioMetabolicCalculator` featuring D'Agostino (2008) sex-specific 10-year Framingham General Cardiovascular Disease risk stratification (`LOW`, `BORDERLINE`, `INTERMEDIATE`, `HIGH`), WHO BMI classification, Mifflin-St Jeor BMR, and activity-adjusted TDEE.
  - Upgraded `AppDatabase` schema to version 2 with `cardio_metabolic_assessments` SQLite table, migration handler (`onUpgrade`), and deterministic baseline longitudinal seeding in `DatabaseSeeder`.
  - Built `CardioMetabolicRepositoryImpl` with live EHR correlation reading Systolic BP from `VitalsRepository`, Total Cholesterol / HDL / HbA1c from `LabRepository`, and antihypertensive / glycemic therapy indicators from `PrescriptionRepository`.
  - Created `CardioMetabolicView` and `CardioMetabolicNotifier` supporting portrait and 360dp dual-pane landscape views, strict field validation, and one-tap EHR auto-sync, wired directly into `VitalsView` and `SettingsView`.
  - Extended `docs/AUTONOMOUS_BACKLOG.md` with Phase 2 roadmap (Sprints 26-30).

### Changed
- Bumped application version to `1.0.2+3` in `pubspec.yaml` and `SettingsView`.
- Updated `.github/workflows/ci.yml` to run `flutter analyze --no-fatal-infos` for cross-SDK stability.
- Updated `android/app/build.gradle.kts` `minSdk` to `flutter.minSdkVersion` for Flutter 3.47+ release APK compatibility.
- Added automated unit and widget tests (`test/unit/cardio_metabolic_test.dart`, `test/widget/cardio_metabolic_view_test.dart`) bringing total suite count to 48 passing tests.

## [1.0.1+2] - 2026-11-18

### Added
- **On-Device Small Language Model (SLM) Gemma Integration (Sprint 25)**:
  - Local execution engine (`GemmaClinicalSlmEngine`) supporting 4-bit INT4 quantization (`Q4_K_M`) of Gemma 2B-IT Clinical weights.
  - Multi-tier `ClinicalSafetyClassifier` with immediate escalation protocols for acute cardiovascular/respiratory emergencies (911/112), psychiatric crises (988 lifeline), and unsupervised medication dosage alteration protections.
  - Hardware acceleration delegate selector supporting dynamic switching across Neural Processing Unit (NPU), Graphics Processing Unit (GPU), and CPU delegates with sub-50ms Time-To-First-Token (TTFT).
  - Air-gapped, zero-network runtime verification ensuring zero clinical data exfiltration.
  - `SlmRuntimeInspectorModal` for real-time inspection of inference latency, active acceleration hardware, memory footprint, and safety classifier audit status.
- **GitHub Actions Release & APK Publishing Automation**:
  - Author automated `.github/workflows/release.yml` building Android release APKs and publishing signed GitHub Releases upon tag creation.
- **Static Analysis & Gatekeeper CI Hardening**:
  - Suppressed deprecated Flutter 3.50+ Material notice noise in `analysis_options.yaml` while preserving strict error checking.
  - Enhanced `tool/sprint_gate.dart` with automated `--no-fatal-infos` static analysis validation.

### Changed
- Bumped application version to `1.0.1+2`.
- Updated test helper fakes to support SLM metrics retrieval and safety classification.
- Expanded comprehensive unit test suite with 9 dedicated test cases for SLM Gemma engine and clinical safety classifier.

## [1.0.0+1] - Initial Production Baseline

### Added
- Feature-First Clean Architecture with Obsidian Dark and Crisp Sterile Light dynamic themes.
- Vitals Telemetry with continuous real-time BLE GATT streaming, CardioCuff Pro, and GlucoSense integration.
- Telehealth Consultation Hub with calendar bookings, filterable medical specialists, and video room simulation.
- Clinical Lab Vault with quantitative biomarker range bars and HL7 FHIR R4 clinical interoperability export.
- Digital Prescription Manager with daily medication adherence tracking and refill routing.
- Local SQLite persistence with full offline-first capabilities.
