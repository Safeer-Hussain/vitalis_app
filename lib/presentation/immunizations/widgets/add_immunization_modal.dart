import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/clinical/clinical_code_catalog.dart';
import '../../../core/utils/app_feedback.dart';
import '../immunization_allergy_notifier.dart';

class AddImmunizationModal extends ConsumerStatefulWidget {
  const AddImmunizationModal({super.key});

  @override
  ConsumerState<AddImmunizationModal> createState() =>
      _AddImmunizationModalState();
}

class _AddImmunizationModalState extends ConsumerState<AddImmunizationModal> {
  final _formKey = GlobalKey<FormState>();

  final _vaccineNameController = TextEditingController();
  final _cvxController = TextEditingController();
  final _doseSeriesController = TextEditingController();
  final _doseNumberController = TextEditingController(text: '1');
  final _totalDosesController = TextEditingController(text: '1');
  final _lotController = TextEditingController();
  final _manufacturerController = TextEditingController();
  final _providerController = TextEditingController(
    text: 'Vitalis Preventive Care Clinic',
  );
  final _notesController = TextEditingController();

  String _selectedTemplateName = 'Custom Entry';
  String _administrationSite = 'Left Deltoid IM';
  String _verificationStatus = 'VERIFIED';
  DateTime _administeredDate = DateTime.now();
  DateTime? _nextBoosterDate;

  static const List<String> _sites = [
    'Left Deltoid IM',
    'Right Deltoid IM',
    'Left Vastus Lateralis IM',
    'Right Vastus Lateralis IM',
    'Subcutaneous Left Arm',
  ];

  @override
  void dispose() {
    _vaccineNameController.dispose();
    _cvxController.dispose();
    _doseSeriesController.dispose();
    _doseNumberController.dispose();
    _totalDosesController.dispose();
    _lotController.dispose();
    _manufacturerController.dispose();
    _providerController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _applyTemplate(String name) {
    setState(() {
      _selectedTemplateName = name;
      final match = ClinicalCodeCatalog.vaccines.where((v) => v.name == name);
      if (match.isNotEmpty) {
        final tpl = match.first;
        _vaccineNameController.text = tpl.name;
        _cvxController.text = tpl.cvxCode;
        _manufacturerController.text = tpl.defaultManufacturer;
        _totalDosesController.text = tpl.defaultTotalDoses.toString();
        _doseSeriesController.text = tpl.defaultSeriesLabel;
      }
    });
  }

  Future<void> _pickDate({required bool isBooster}) async {
    final now = DateTime.now();
    final initial = isBooster
        ? (_nextBoosterDate ?? now.add(const Duration(days: 180)))
        : _administeredDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: isBooster ? now : DateTime(1950),
      lastDate: isBooster ? DateTime(now.year + 15) : now,
    );
    if (picked != null) {
      setState(() {
        if (isBooster) {
          _nextBoosterDate = picked;
        } else {
          _administeredDate = picked;
        }
      });
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final doseNum = int.parse(_doseNumberController.text.trim());
    final totalDoses = int.parse(_totalDosesController.text.trim());

    await ref
        .read(immunizationAllergyNotifierProvider.notifier)
        .addImmunization(
          vaccineName: _vaccineNameController.text,
          cvxCode: _cvxController.text,
          doseSeries: _doseSeriesController.text,
          doseNumber: doseNum,
          totalDosesInSeries: totalDoses,
          lotNumber: _lotController.text,
          manufacturer: _manufacturerController.text,
          administrationSite: _administrationSite,
          administeredDate: _administeredDate,
          nextBoosterDate: _nextBoosterDate,
          providerName: _providerController.text,
          verificationStatus: _verificationStatus,
          clinicalNotes: _notesController.text,
        );

    if (mounted) {
      Navigator.of(context).pop();
      AppFeedback.showSuccess(
        context,
        'Recorded ${_vaccineNameController.text.trim()} (CVX ${_cvxController.text.trim()}) to immunization ledger.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final dateFmt = DateFormat('MMM d, yyyy');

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
                        color: colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.vaccines_rounded,
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Log Immunization Dose',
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
                    labelText: 'CDC CVX Vaccine Template',
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: 'Custom Entry',
                      child: Text('Custom Vaccine Entry'),
                    ),
                    ...ClinicalCodeCatalog.vaccines.map(
                      (v) => DropdownMenuItem(
                        value: v.name,
                        child: Text(
                          '${v.name} (CVX ${v.cvxCode})',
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
                  controller: _vaccineNameController,
                  decoration: const InputDecoration(
                    labelText: 'Vaccine Name *',
                    isDense: true,
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Vaccine name is required'
                      : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _cvxController,
                        decoration: const InputDecoration(
                          labelText: 'CVX Code *',
                          hintText: 'e.g. 207',
                          isDense: true,
                          errorMaxLines: 2,
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'CVX code required';
                          }
                          if (!RegExp(r'^\d{2,4}$').hasMatch(v.trim())) {
                            return '2-4 digits';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _lotController,
                        decoration: const InputDecoration(
                          labelText: 'Lot Number *',
                          hintText: 'e.g. MOD-441A',
                          isDense: true,
                          errorMaxLines: 2,
                        ),
                        validator: (v) => (v == null || v.trim().length < 3)
                            ? 'Min 3 chars'
                            : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _doseSeriesController,
                        decoration: const InputDecoration(
                          labelText: 'Series Label *',
                          hintText: 'Primary / Booster',
                          isDense: true,
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Series required'
                            : null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _doseNumberController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Dose # *',
                          isDense: true,
                        ),
                        validator: (v) {
                          final n = int.tryParse(v ?? '');
                          if (n == null || n < 1 || n > 10) return '1-10';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _totalDosesController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Total *',
                          isDense: true,
                        ),
                        validator: (v) {
                          final total = int.tryParse(v ?? '');
                          final num =
                              int.tryParse(_doseNumberController.text) ?? 1;
                          if (total == null || total < num || total > 10) {
                            return '>= Dose';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _manufacturerController,
                  decoration: const InputDecoration(
                    labelText: 'Manufacturer *',
                    isDense: true,
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Manufacturer is required'
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _administrationSite,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Administration Site',
                    isDense: true,
                  ),
                  items: _sites
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _administrationSite = val);
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickDate(isBooster: false),
                        icon: const Icon(Icons.event_rounded, size: 16),
                        label: Text(
                          'Given: ${dateFmt.format(_administeredDate)}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickDate(isBooster: true),
                        icon: const Icon(Icons.update_rounded, size: 16),
                        label: Text(
                          _nextBoosterDate != null
                              ? 'Booster: ${dateFmt.format(_nextBoosterDate!)}'
                              : 'Booster Date',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _providerController,
                  decoration: const InputDecoration(
                    labelText: 'Administering Clinic / Provider *',
                    isDense: true,
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Provider is required'
                      : null,
                ),
                const SizedBox(height: 12),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'VERIFIED',
                      label: Text('Clinic Verified'),
                      icon: Icon(Icons.verified_rounded, size: 16),
                    ),
                    ButtonSegment(
                      value: 'PATIENT_REPORTED',
                      label: Text('Self-Reported'),
                      icon: Icon(Icons.person_outline_rounded, size: 16),
                    ),
                  ],
                  selected: {_verificationStatus},
                  onSelectionChanged: (s) =>
                      setState(() => _verificationStatus = s.first),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notesController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Clinical Notes (optional)',
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: _submit,
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Save Immunization Record'),
                  style: FilledButton.styleFrom(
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
