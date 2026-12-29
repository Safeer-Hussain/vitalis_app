import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clinical/clinical_code_catalog.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../data/models/structured_allergy_model.dart';
import '../immunization_allergy_notifier.dart';

class AddAllergyModal extends ConsumerStatefulWidget {
  const AddAllergyModal({super.key});

  @override
  ConsumerState<AddAllergyModal> createState() => _AddAllergyModalState();
}

class _AddAllergyModalState extends ConsumerState<AddAllergyModal> {
  final _formKey = GlobalKey<FormState>();

  final _allergenController = TextEditingController();
  final _snomedController = TextEditingController();
  final _reactionController = TextEditingController();
  final _crossTokensController = TextEditingController();
  final _notesController = TextEditingController();

  String _selectedTemplateName = 'Custom Entry';
  String _category = 'MEDICATION';
  AllergySeverity _severity = AllergySeverity.moderate;
  bool _requiresEpinephrine = false;

  static const List<String> _categories = [
    'MEDICATION',
    'FOOD',
    'ENVIRONMENTAL',
    'BIOLOGIC',
  ];

  @override
  void dispose() {
    _allergenController.dispose();
    _snomedController.dispose();
    _reactionController.dispose();
    _crossTokensController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _applyTemplate(String name) {
    setState(() {
      _selectedTemplateName = name;
      final match = ClinicalCodeCatalog.allergens.where((a) => a.name == name);
      if (match.isNotEmpty) {
        final tpl = match.first;
        _allergenController.text = tpl.name;
        _snomedController.text = tpl.snomedCode;
        _category = tpl.defaultCategory;
        _crossTokensController.text = tpl.crossReactivityTokens.join(', ');
      }
    });
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final tokens = _crossTokensController.text
        .split(',')
        .map((e) => e.trim().toLowerCase())
        .where((e) => e.isNotEmpty)
        .toList();

    await ref
        .read(immunizationAllergyNotifierProvider.notifier)
        .addAllergy(
          allergenName: _allergenController.text,
          snomedCode: _snomedController.text,
          category: _category,
          severity: _severity,
          reactionManifestation: _reactionController.text,
          onsetDate: DateTime.now(),
          requiresEpinephrine:
              _requiresEpinephrine || _severity == AllergySeverity.anaphylaxis,
          crossReactivityTokens: tokens,
          clinicalNotes: _notesController.text,
        );

    if (mounted) {
      Navigator.of(context).pop();
      AppFeedback.showSuccess(
        context,
        'Added ${_allergenController.text.trim()} (${_severity.code}) to allergy safety ledger.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.warning_amber_rounded,
                        color: colorScheme.onErrorContainer,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Log Structured Allergy',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _selectedTemplateName,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'SNOMED CT Allergen Template',
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: 'Custom Entry',
                      child: Text('Custom Allergen Entry'),
                    ),
                    ...ClinicalCodeCatalog.allergens.map(
                      (a) => DropdownMenuItem(
                        value: a.name,
                        child: Text(
                          '${a.name} (${a.snomedCode})',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ),
                  ],
                  onChanged: (val) {
                    if (val != null) _applyTemplate(val);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _allergenController,
                  decoration: const InputDecoration(
                    labelText: 'Allergen Name *',
                    isDense: true,
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Allergen name is required'
                      : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _snomedController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'SNOMED CT Code *',
                          hintText: 'e.g. 764146007',
                          isDense: true,
                          errorMaxLines: 2,
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Code required';
                          }
                          if (!RegExp(r'^\d{6,18}$').hasMatch(v.trim())) {
                            return '6-18 digits';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _category,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Category',
                          isDense: true,
                        ),
                        items: _categories
                            .map(
                              (c) => DropdownMenuItem(
                                value: c,
                                child: Text(
                                  c,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) setState(() => _category = val);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Reaction Severity Stratification',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                SegmentedButton<AllergySeverity>(
                  segments: const [
                    ButtonSegment(
                      value: AllergySeverity.mild,
                      label: Text('MILD', style: TextStyle(fontSize: 11)),
                    ),
                    ButtonSegment(
                      value: AllergySeverity.moderate,
                      label: Text('MODERATE', style: TextStyle(fontSize: 11)),
                    ),
                    ButtonSegment(
                      value: AllergySeverity.anaphylaxis,
                      label: Text(
                        'ANAPHYLAXIS',
                        style: TextStyle(fontSize: 10),
                      ),
                    ),
                  ],
                  selected: {_severity},
                  onSelectionChanged: (sel) {
                    setState(() {
                      _severity = sel.first;
                      if (_severity == AllergySeverity.anaphylaxis) {
                        _requiresEpinephrine = true;
                      }
                    });
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _reactionController,
                  decoration: const InputDecoration(
                    labelText: 'Reaction Manifestation *',
                    hintText: 'e.g. Urticaria, bronchospasm, angioedema',
                    isDense: true,
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Document observed reaction'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _crossTokensController,
                  decoration: const InputDecoration(
                    labelText: 'Cross-Reactivity Trigger Terms',
                    hintText: 'Comma-separated (e.g. amoxicillin, ampicillin)',
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Epinephrine Auto-Injector Required',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Flagged automatically for ANAPHYLAXIS severity',
                    style: TextStyle(fontSize: 11),
                  ),
                  value: _requiresEpinephrine,
                  onChanged: _severity == AllergySeverity.anaphylaxis
                      ? null
                      : (val) => setState(() => _requiresEpinephrine = val),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _notesController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Clinical Stewardship Notes (optional)',
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: _submit,
                  icon: const Icon(Icons.shield_rounded),
                  label: const Text('Save Allergy Safety Record'),
                  style: FilledButton.styleFrom(
                    backgroundColor: _severity == AllergySeverity.anaphylaxis
                        ? colorScheme.error
                        : colorScheme.primary,
                    foregroundColor: _severity == AllergySeverity.anaphylaxis
                        ? colorScheme.onError
                        : colorScheme.onPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
