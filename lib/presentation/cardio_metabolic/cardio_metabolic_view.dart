import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/clinical/cardio_metabolic_calculator.dart';
import '../../core/utils/app_feedback.dart';
import '../../data/models/cardio_metabolic_model.dart';
import 'cardio_metabolic_notifier.dart';

class CardioMetabolicView extends ConsumerStatefulWidget {
  const CardioMetabolicView({super.key});

  @override
  ConsumerState<CardioMetabolicView> createState() =>
      _CardioMetabolicViewState();
}

class _CardioMetabolicViewState extends ConsumerState<CardioMetabolicView> {
  final _formKey = GlobalKey<FormState>();

  final _ageController = TextEditingController(text: '38');
  final _heightController = TextEditingController(text: '176');
  final _weightController = TextEditingController(text: '74.2');
  final _sbpController = TextEditingController(text: '118');
  final _totalCholController = TextEditingController(text: '168');
  final _hdlCholController = TextEditingController(text: '62');

  BiologicalSex _sex = BiologicalSex.male;
  ActivityLevel _activityLevel = ActivityLevel.moderate;
  bool _isSmoker = false;
  bool _hasDiabetes = false;
  bool _onBpTreatment = true;
  bool _initializedFromHistory = false;

  @override
  void dispose() {
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _sbpController.dispose();
    _totalCholController.dispose();
    _hdlCholController.dispose();
    super.dispose();
  }

  void _hydrateInitialForm(CardioMetabolicState state) {
    if (_initializedFromHistory || state.isLoading) return;
    _initializedFromHistory = true;
    final latest = state.latestAssessment;
    if (latest != null) {
      _ageController.text = latest.age.toString();
      _heightController.text = latest.heightCm.toStringAsFixed(0);
      _weightController.text = latest.weightKg.toStringAsFixed(1);
      _sbpController.text = latest.systolicBp.toString();
      _totalCholController.text = latest.totalCholesterol.toStringAsFixed(0);
      _hdlCholController.text = latest.hdlCholesterol.toStringAsFixed(0);
      _sex = latest.biologicalSex;
      _activityLevel = latest.activityLevel;
      _isSmoker = latest.isSmoker;
      _hasDiabetes = latest.hasDiabetes;
      _onBpTreatment = latest.onBpTreatment;
    }
  }

  Future<void> _syncLiveClinicalData() async {
    final baseline = await ref
        .read(cardioMetabolicNotifierProvider.notifier)
        .syncFromLiveClinicalRecords();
    setState(() {
      _sbpController.text = baseline.systolicBp.toString();
      _totalCholController.text = baseline.totalCholesterol.toStringAsFixed(0);
      _hdlCholController.text = baseline.hdlCholesterol.toStringAsFixed(0);
      _onBpTreatment = baseline.onBpTreatment;
      _hasDiabetes = baseline.hasDiabetesIndicator;
    });
    if (mounted) {
      AppFeedback.showInfo(
        context,
        baseline.syncedSourceSummary ??
            'Populated latest Vitals, Lipids & Prescription context.',
      );
    }
  }

  Future<void> _submitCalculation() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusManager.instance.primaryFocus?.unfocus();

    final age = int.parse(_ageController.text.trim());
    final heightCm = double.parse(_heightController.text.trim());
    final weightKg = double.parse(_weightController.text.trim());
    final systolicBp = int.parse(_sbpController.text.trim());
    final totalChol = double.parse(_totalCholController.text.trim());
    final hdlChol = double.parse(_hdlCholController.text.trim());

    final record = await ref
        .read(cardioMetabolicNotifierProvider.notifier)
        .computeAndSaveAssessment(
          age: age,
          biologicalSex: _sex,
          heightCm: heightCm,
          weightKg: weightKg,
          activityLevel: _activityLevel,
          systolicBp: systolicBp,
          totalCholesterol: totalChol,
          hdlCholesterol: hdlChol,
          isSmoker: _isSmoker,
          hasDiabetes: _hasDiabetes,
          onBpTreatment: _onBpTreatment,
        );

    if (mounted) {
      AppFeedback.showSuccess(
        context,
        'Saved Assessment: 10-Yr CVD Risk ${record.framinghamRiskPercent.toStringAsFixed(1)}% (${record.riskTier.code}), BMI ${record.bmi.toStringAsFixed(1)}.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(cardioMetabolicNotifierProvider);
    _hydrateInitialForm(state);

    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    return GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      behavior: HitTestBehavior.translucent,
      child: Scaffold(
        appBar: PreferredSize(
          preferredSize: Size.fromHeight(isLandscape ? 36.0 : 56.0),
          child: AppBar(
            toolbarHeight: isLandscape ? 36.0 : 56.0,
            title: Text(
              'Cardio-Metabolic & Framingham CVD',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: isLandscape ? 13 : 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            actions: [
              IconButton(
                visualDensity: VisualDensity.compact,
                iconSize: isLandscape ? 18 : 22,
                tooltip: 'Sync Live Vitals & Lipids',
                icon: const Icon(Icons.sync_rounded),
                onPressed: _syncLiveClinicalData,
              ),
            ],
          ),
        ),
        body: state.isLoading
            ? const Center(child: CircularProgressIndicator())
            : isLandscape
            ? _buildLandscapeLayout(context, state)
            : _buildPortraitLayout(context, state),
      ),
    );
  }

  Widget _buildPortraitLayout(
    BuildContext context,
    CardioMetabolicState state,
  ) {
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      children: [
        _buildRiskSummaryCard(context, state),
        const SizedBox(height: 12),
        _buildMetabolicCardsRow(context, state.latestAssessment),
        const SizedBox(height: 12),
        _buildClinicalFormCard(context, state),
        const SizedBox(height: 12),
        _buildRecommendationsCard(context, state),
        const SizedBox(height: 12),
        _buildHistorySection(context, state),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildLandscapeLayout(
    BuildContext context,
    CardioMetabolicState state,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Left Pane: Quantitative Risk Score, Metabolic Summary & History
        Expanded(
          flex: 5,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildRiskSummaryCard(context, state),
                const SizedBox(height: 10),
                _buildMetabolicCardsRow(context, state.latestAssessment),
                const SizedBox(height: 10),
                _buildRecommendationsCard(context, state),
                const SizedBox(height: 10),
                _buildHistorySection(context, state),
              ],
            ),
          ),
        ),
        // Right Pane: Validated Biometric & Lipid Parameters Form
        Expanded(
          flex: 6,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [_buildClinicalFormCard(context, state)],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRiskSummaryCard(
    BuildContext context,
    CardioMetabolicState state,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final assessment = state.latestAssessment;
    final riskPercent = assessment?.framinghamRiskPercent ?? 2.5;
    final riskTier = assessment?.riskTier ?? CardioRiskTier.low;

    final Color accentColor;
    final Color badgeBg;
    final Color badgeFg;
    switch (riskTier) {
      case CardioRiskTier.low:
        accentColor = colorScheme.primary;
        badgeBg = colorScheme.primaryContainer;
        badgeFg = colorScheme.onPrimaryContainer;
      case CardioRiskTier.borderline:
        accentColor = colorScheme.secondary;
        badgeBg = colorScheme.secondaryContainer;
        badgeFg = colorScheme.onSecondaryContainer;
      case CardioRiskTier.intermediate:
        accentColor = colorScheme.tertiary;
        badgeBg = colorScheme.tertiaryContainer;
        badgeFg = colorScheme.onTertiaryContainer;
      case CardioRiskTier.high:
        accentColor = colorScheme.error;
        badgeBg = colorScheme.errorContainer;
        badgeFg = colorScheme.onErrorContainer;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.favorite_rounded, color: accentColor, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '10-Year Framingham CVD Risk',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    riskTier.code,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: badgeFg,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '${riskPercent.toStringAsFixed(1)}%',
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    color: accentColor,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    riskTier.label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (riskPercent / 30.0).clamp(0.03, 1.0),
                minHeight: 8,
                backgroundColor: colorScheme.surfaceContainerHighest,
                valueColor: AlwaysStoppedAnimation<Color>(accentColor),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              riskTier.guidance,
              style: TextStyle(
                fontSize: 11,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetabolicCardsRow(
    BuildContext context,
    CardioMetabolicModel? assessment,
  ) {
    final bmi = assessment?.bmi ?? 24.0;
    final bmr = assessment?.bmrKcal ?? 1657.0;
    final tdee = assessment?.tdeeKcal ?? 2568.4;

    return Row(
      children: [
        Expanded(
          child: _buildMiniStatTile(
            context,
            label: 'BMI',
            value: bmi.toStringAsFixed(1),
            unit: 'kg/m2',
            icon: Icons.monitor_weight_outlined,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildMiniStatTile(
            context,
            label: 'BMR',
            value: bmr.round().toString(),
            unit: 'kcal/d',
            icon: Icons.local_fire_department_outlined,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildMiniStatTile(
            context,
            label: 'TDEE',
            value: tdee.round().toString(),
            unit: 'kcal/d',
            icon: Icons.bolt_rounded,
          ),
        ),
      ],
    );
  }

  Widget _buildMiniStatTile(
    BuildContext context, {
    required String label,
    required String value,
    required String unit,
    required IconData icon,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: colorScheme.secondary),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: colorScheme.onSurface,
            ),
          ),
          Text(
            unit,
            style: TextStyle(fontSize: 10, color: colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _buildClinicalFormCard(
    BuildContext context,
    CardioMetabolicState state,
  ) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.tune_rounded,
                    size: 18,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Clinical Biometric & Lipid Profile',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _syncLiveClinicalData,
                    icon: const Icon(Icons.sync_rounded, size: 15),
                    label: const Text(
                      'Auto-Sync EHR',
                      style: TextStyle(fontSize: 11),
                    ),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ],
              ),
              if (state.syncedBaseline?.syncedSourceSummary != null) ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    state.syncedBaseline!.syncedSourceSummary!,
                    style: TextStyle(
                      fontSize: 11,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              SegmentedButton<BiologicalSex>(
                segments: const [
                  ButtonSegment(
                    value: BiologicalSex.male,
                    label: Text('Male'),
                    icon: Icon(Icons.male_rounded, size: 16),
                  ),
                  ButtonSegment(
                    value: BiologicalSex.female,
                    label: Text('Female'),
                    icon: Icon(Icons.female_rounded, size: 16),
                  ),
                ],
                selected: {_sex},
                onSelectionChanged: (sel) => setState(() => _sex = sel.first),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _ageController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Age (yrs) *',
                        isDense: true,
                        errorMaxLines: 2,
                      ),
                      validator: (v) {
                        final n = int.tryParse(v ?? '');
                        if (n == null || n < 18 || n > 110) {
                          return '18-110 yrs';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _heightController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Height (cm) *',
                        isDense: true,
                        errorMaxLines: 2,
                      ),
                      validator: (v) {
                        final n = double.tryParse(v ?? '');
                        if (n == null || n < 100 || n > 250) {
                          return '100-250 cm';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _weightController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Weight (kg) *',
                        isDense: true,
                        errorMaxLines: 2,
                      ),
                      validator: (v) {
                        final n = double.tryParse(v ?? '');
                        if (n == null || n < 25 || n > 300) {
                          return '25-300 kg';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _sbpController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Systolic BP *',
                        isDense: true,
                        errorMaxLines: 2,
                      ),
                      validator: (v) {
                        final n = int.tryParse(v ?? '');
                        if (n == null || n < 70 || n > 260) {
                          return '70-260 mmHg';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _totalCholController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Total Chol *',
                        isDense: true,
                        errorMaxLines: 2,
                      ),
                      validator: (v) {
                        final n = double.tryParse(v ?? '');
                        if (n == null || n < 80 || n > 500) {
                          return '80-500 mg/dL';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _hdlCholController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'HDL Chol *',
                        isDense: true,
                        errorMaxLines: 2,
                      ),
                      validator: (v) {
                        final n = double.tryParse(v ?? '');
                        if (n == null || n < 15 || n > 150) {
                          return '15-150 mg/dL';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<ActivityLevel>(
                initialValue: _activityLevel,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Metabolic Activity Factor',
                  isDense: true,
                ),
                items: ActivityLevel.values.map((level) {
                  return DropdownMenuItem(
                    value: level,
                    child: Text(
                      '${level.label} (${level.multiplier}x)',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13),
                    ),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _activityLevel = val);
                },
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  FilterChip(
                    label: const Text(
                      'Antihypertensive Meds',
                      style: TextStyle(fontSize: 11),
                    ),
                    selected: _onBpTreatment,
                    onSelected: (val) => setState(() => _onBpTreatment = val),
                    visualDensity: VisualDensity.compact,
                  ),
                  FilterChip(
                    label: const Text(
                      'Diabetes Mellitus',
                      style: TextStyle(fontSize: 11),
                    ),
                    selected: _hasDiabetes,
                    onSelected: (val) => setState(() => _hasDiabetes = val),
                    visualDensity: VisualDensity.compact,
                  ),
                  FilterChip(
                    label: const Text(
                      'Current Smoker',
                      style: TextStyle(fontSize: 11),
                    ),
                    selected: _isSmoker,
                    onSelected: (val) => setState(() => _isSmoker = val),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: _submitCalculation,
                icon: const Icon(Icons.calculate_rounded),
                label: const Text('Compute & Save Assessment'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecommendationsCard(
    BuildContext context,
    CardioMetabolicState state,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final recommendations =
        state.latestEvaluation?.clinicalRecommendations ??
        const [
          'Press Compute & Save Assessment to generate personalized preventive guidance.',
        ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.medical_information_outlined,
                  size: 18,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Clinical Risk Mitigation Insights',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...recommendations.map(
              (rec) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Icon(
                        Icons.circle,
                        size: 6,
                        color: colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        rec,
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistorySection(
    BuildContext context,
    CardioMetabolicState state,
  ) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.history_rounded, size: 18, color: colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Longitudinal Vault History (${state.history.length})',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (state.history.isEmpty)
          Text(
            'No saved cardio-metabolic snapshots in SQLite vault.',
            style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
          )
        else
          ...state.history.map((item) {
            final dateStr = DateFormat('MMM d, h:mm a').format(item.timestamp);
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainer,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '10-Yr CVD: ${item.framinghamRiskPercent.toStringAsFixed(1)}% (${item.riskTier.code}) • BMI ${item.bmi.toStringAsFixed(1)}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$dateStr • SBP ${item.systolicBp} mmHg • TDEE ${item.tdeeKcal.round()} kcal',
                          style: TextStyle(
                            fontSize: 10,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    tooltip: 'Delete Assessment',
                    onPressed: () {
                      ref
                          .read(cardioMetabolicNotifierProvider.notifier)
                          .deleteAssessment(item.id);
                      AppFeedback.showInfo(
                        context,
                        'Removed assessment record from SQLite vault.',
                      );
                    },
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }
}
