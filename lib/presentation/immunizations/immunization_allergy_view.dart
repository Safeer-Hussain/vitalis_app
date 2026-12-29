import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/utils/app_feedback.dart';
import '../../data/models/immunization_record_model.dart';
import '../../data/models/structured_allergy_model.dart';
import 'immunization_allergy_notifier.dart';
import 'widgets/add_allergy_modal.dart';
import 'widgets/add_immunization_modal.dart';

class ImmunizationAllergyView extends ConsumerStatefulWidget {
  final int initialTab;

  const ImmunizationAllergyView({super.key, this.initialTab = 0});

  @override
  ConsumerState<ImmunizationAllergyView> createState() =>
      _ImmunizationAllergyViewState();
}

class _ImmunizationAllergyViewState
    extends ConsumerState<ImmunizationAllergyView> {
  final _searchController = TextEditingController();
  bool _appliedInitialTab = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openAddModal(BuildContext context, int activeTab) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => activeTab == 0
          ? const AddImmunizationModal()
          : const AddAllergyModal(),
    );
  }

  void _openDetailSheet(
    BuildContext context, {
    ImmunizationRecordModel? immunization,
    StructuredAllergyModel? allergy,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: immunization != null
              ? _buildImmunizationDetail(sheetContext, immunization, true)
              : _buildAllergyDetail(sheetContext, allergy!, true),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(immunizationAllergyNotifierProvider);
    final notifier = ref.read(immunizationAllergyNotifierProvider.notifier);

    if (!_appliedInitialTab) {
      _appliedInitialTab = true;
      if (widget.initialTab != state.selectedTab) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          notifier.setTab(widget.initialTab);
        });
      }
    }

    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    return GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      behavior: HitTestBehavior.translucent,
      child: Scaffold(
        floatingActionButton: FloatingActionButton.extended(
          heroTag: 'fab_immunization_allergy_add',
          onPressed: () => _openAddModal(context, state.selectedTab),
          icon: Icon(
            state.selectedTab == 0
                ? Icons.vaccines_rounded
                : Icons.add_alert_rounded,
          ),
          label: Text(state.selectedTab == 0 ? 'Add Vaccine' : 'Add Allergy'),
        ),
        appBar: PreferredSize(
          preferredSize: Size.fromHeight(isLandscape ? 36.0 : 56.0),
          child: AppBar(
            toolbarHeight: isLandscape ? 36.0 : 56.0,
            title: Text(
              'Immunizations & Allergy Ledger',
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
                tooltip: 'Refresh Ledger',
                icon: const Icon(Icons.refresh_rounded),
                onPressed: () => notifier.loadLedger(),
              ),
            ],
          ),
        ),
        body: state.isLoading
            ? const Center(child: CircularProgressIndicator())
            : isLandscape
            ? _buildLandscapeLayout(context, state, notifier)
            : _buildPortraitLayout(context, state, notifier),
      ),
    );
  }

  Widget _buildPortraitLayout(
    BuildContext context,
    ImmunizationAllergyState state,
    ImmunizationAllergyNotifier notifier,
  ) {
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      children: [
        _buildKpiStrip(context, state),
        const SizedBox(height: 12),
        _buildTabToggle(context, state, notifier),
        const SizedBox(height: 10),
        _buildSearchField(context, notifier, state.selectedTab),
        const SizedBox(height: 8),
        _buildFilterChips(context, state, notifier),
        const SizedBox(height: 12),
        if (state.selectedTab == 0)
          ..._buildImmunizationList(context, state, notifier, false)
        else
          ..._buildAllergyList(context, state, notifier, false),
        const SizedBox(height: 80),
      ],
    );
  }

  Widget _buildLandscapeLayout(
    BuildContext context,
    ImmunizationAllergyState state,
    ImmunizationAllergyNotifier notifier,
  ) {
    final selectedImm = state.selectedImmunization;
    final selectedAlg = state.selectedAllergy;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Left Master Pane
        Expanded(
          flex: 5,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildKpiStrip(context, state),
                const SizedBox(height: 8),
                _buildTabToggle(context, state, notifier),
                const SizedBox(height: 8),
                _buildSearchField(context, notifier, state.selectedTab),
                const SizedBox(height: 6),
                _buildFilterChips(context, state, notifier),
                const SizedBox(height: 8),
                if (state.selectedTab == 0)
                  ..._buildImmunizationList(context, state, notifier, true)
                else
                  ..._buildAllergyList(context, state, notifier, true),
                const SizedBox(height: 72),
              ],
            ),
          ),
        ),
        // Right Detail Pane
        Expanded(
          flex: 6,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: state.selectedTab == 0
                ? (selectedImm == null
                      ? _buildEmptyDetail(
                          context,
                          'Select a vaccine dose record to inspect CVX & lot details.',
                        )
                      : Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: _buildImmunizationDetail(
                              context,
                              selectedImm,
                              false,
                            ),
                          ),
                        ))
                : (selectedAlg == null
                      ? _buildEmptyDetail(
                          context,
                          'Select an allergy record to inspect SNOMED CT code & safety gating.',
                        )
                      : Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: _buildAllergyDetail(
                              context,
                              selectedAlg,
                              false,
                            ),
                          ),
                        )),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyDetail(BuildContext context, String message) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Text(
          message,
          style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
        ),
      ),
    );
  }

  Widget _buildKpiStrip(BuildContext context, ImmunizationAllergyState state) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: _buildKpiTile(
            context,
            label: 'Vaccines',
            value: state.immunizations.length.toString(),
            accent: colorScheme.primary,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: _buildKpiTile(
            context,
            label: 'Boosters',
            value: state.dueBoostersCount.toString(),
            accent: colorScheme.secondary,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: _buildKpiTile(
            context,
            label: 'Allergies',
            value: state.activeAllergiesCount.toString(),
            accent: colorScheme.tertiary,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: _buildKpiTile(
            context,
            label: 'Severe',
            value: state.anaphylaxisCount.toString(),
            accent: colorScheme.error,
          ),
        ),
      ],
    );
  }

  Widget _buildKpiTile(
    BuildContext context, {
    required String label,
    required String value,
    required Color accent,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
          Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 10, color: colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _buildTabToggle(
    BuildContext context,
    ImmunizationAllergyState state,
    ImmunizationAllergyNotifier notifier,
  ) {
    return SegmentedButton<int>(
      segments: const [
        ButtonSegment(
          value: 0,
          label: Text(
            'Immunizations',
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12),
          ),
          icon: Icon(Icons.vaccines_rounded, size: 16),
        ),
        ButtonSegment(
          value: 1,
          label: Text(
            'Allergies',
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12),
          ),
          icon: Icon(Icons.warning_amber_rounded, size: 16),
        ),
      ],
      selected: {state.selectedTab},
      onSelectionChanged: (sel) => notifier.setTab(sel.first),
    );
  }

  Widget _buildSearchField(
    BuildContext context,
    ImmunizationAllergyNotifier notifier,
    int selectedTab,
  ) {
    return TextField(
      controller: _searchController,
      decoration: InputDecoration(
        hintText: selectedTab == 0
            ? 'Search vaccine, CVX code, lot...'
            : 'Search allergen, SNOMED code, reaction...',
        prefixIcon: const Icon(Icons.search_rounded, size: 18),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear_rounded, size: 16),
                onPressed: () {
                  _searchController.clear();
                  notifier.setSearchQuery('');
                  setState(() {});
                },
              )
            : null,
        isDense: true,
      ),
      onChanged: (val) {
        notifier.setSearchQuery(val);
        setState(() {});
      },
    );
  }

  Widget _buildFilterChips(
    BuildContext context,
    ImmunizationAllergyState state,
    ImmunizationAllergyNotifier notifier,
  ) {
    if (state.selectedTab == 0) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            FilterChip(
              label: const Text('All Doses', style: TextStyle(fontSize: 11)),
              selected: !state.onlyBoostersDue,
              onSelected: (_) => notifier.toggleBoostersDueOnly(false),
              visualDensity: VisualDensity.compact,
            ),
            const SizedBox(width: 8),
            FilterChip(
              label: const Text(
                'Boosters Due Soon',
                style: TextStyle(fontSize: 11),
              ),
              selected: state.onlyBoostersDue,
              onSelected: (val) => notifier.toggleBoostersDueOnly(val),
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          FilterChip(
            label: const Text('All', style: TextStyle(fontSize: 11)),
            selected: state.selectedSeverityFilter == null,
            onSelected: (_) => notifier.setSeverityFilter(null),
            visualDensity: VisualDensity.compact,
          ),
          const SizedBox(width: 6),
          ...AllergySeverity.values.reversed.map(
            (sev) => Padding(
              padding: const EdgeInsets.only(right: 6),
              child: FilterChip(
                label: Text(sev.code, style: const TextStyle(fontSize: 11)),
                selected: state.selectedSeverityFilter == sev,
                onSelected: (_) => notifier.setSeverityFilter(sev),
                visualDensity: VisualDensity.compact,
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildImmunizationList(
    BuildContext context,
    ImmunizationAllergyState state,
    ImmunizationAllergyNotifier notifier,
    bool isLandscape,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final list = state.filteredImmunizations;
    if (list.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Text(
            'No matching immunization records found.',
            style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
          ),
        ),
      ];
    }

    final dateFmt = DateFormat('MMM d, yyyy');
    return list.map((rec) {
      final isSelected =
          isLandscape && state.selectedImmunization?.id == rec.id;
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: isSelected
              ? colorScheme.primaryContainer.withAlpha(65)
              : colorScheme.surfaceContainer,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: isSelected
                  ? colorScheme.primary
                  : colorScheme.outlineVariant,
            ),
          ),
          child: ListTile(
            dense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 4,
            ),
            leading: Icon(
              Icons.vaccines_rounded,
              color: rec.isBoosterDueSoon
                  ? colorScheme.secondary
                  : colorScheme.primary,
            ),
            title: Text(
              rec.vaccineName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurface,
              ),
            ),
            subtitle: Text(
              'CVX ${rec.cvxCode} • Dose ${rec.doseNumber}/${rec.totalDosesInSeries} • ${dateFmt.format(rec.administeredDate)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            trailing: rec.isBoosterDueSoon
                ? Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'DUE',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: colorScheme.onSecondaryContainer,
                      ),
                    ),
                  )
                : Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: colorScheme.onSurfaceVariant,
                  ),
            onTap: () {
              notifier.selectImmunization(rec.id);
              if (!isLandscape) {
                _openDetailSheet(context, immunization: rec);
              }
            },
          ),
        ),
      );
    }).toList();
  }

  List<Widget> _buildAllergyList(
    BuildContext context,
    ImmunizationAllergyState state,
    ImmunizationAllergyNotifier notifier,
    bool isLandscape,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final list = state.filteredAllergies;
    if (list.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Text(
            'No matching allergy records found.',
            style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
          ),
        ),
      ];
    }

    return list.map((alg) {
      final isSelected = isLandscape && state.selectedAllergy?.id == alg.id;
      final colors = _severityColors(colorScheme, alg.severity);
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: isSelected
              ? colors.bg.withAlpha(90)
              : colorScheme.surfaceContainer,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: isSelected ? colors.accent : colorScheme.outlineVariant,
            ),
          ),
          child: ListTile(
            dense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 4,
            ),
            leading: Icon(Icons.warning_amber_rounded, color: colors.accent),
            title: Text(
              alg.allergenName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurface,
              ),
            ),
            subtitle: Text(
              'SNOMED ${alg.snomedCode} • ${alg.category} • ${alg.clinicalStatus}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: colors.bg,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                alg.severity.code,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: colors.fg,
                ),
              ),
            ),
            onTap: () {
              notifier.selectAllergy(alg.id);
              if (!isLandscape) {
                _openDetailSheet(context, allergy: alg);
              }
            },
          ),
        ),
      );
    }).toList();
  }

  Widget _buildImmunizationDetail(
    BuildContext context,
    ImmunizationRecordModel rec,
    bool inBottomSheet,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final dateFmt = DateFormat('MMM d, yyyy');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(Icons.vaccines_rounded, color: colorScheme.primary, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                rec.vaccineName,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                rec.verificationStatus,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: colorScheme.onPrimaryContainer,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _detailRow(context, 'CDC CVX Code', rec.cvxCode),
        _detailRow(
          context,
          'Dose Series',
          '${rec.doseSeries} (${rec.doseNumber} of ${rec.totalDosesInSeries})',
        ),
        _detailRow(context, 'Lot Number', rec.lotNumber),
        _detailRow(context, 'Manufacturer', rec.manufacturer),
        _detailRow(context, 'Administration Site', rec.administrationSite),
        _detailRow(
          context,
          'Date Administered',
          dateFmt.format(rec.administeredDate),
        ),
        _detailRow(
          context,
          'Next Booster Due',
          rec.nextBoosterDate != null
              ? dateFmt.format(rec.nextBoosterDate!)
              : 'Not scheduled',
        ),
        _detailRow(context, 'Provider / Facility', rec.providerName),
        if (rec.clinicalNotes.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              rec.clinicalNotes,
              style: TextStyle(
                fontSize: 12,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: () {
            ref
                .read(immunizationAllergyNotifierProvider.notifier)
                .deleteImmunization(rec.id);
            if (inBottomSheet) Navigator.of(context).pop();
            AppFeedback.showInfo(context, 'Immunization record deleted.');
          },
          icon: Icon(Icons.delete_outline_rounded, color: colorScheme.error),
          label: Text(
            'Remove Record',
            style: TextStyle(color: colorScheme.error),
          ),
        ),
      ],
    );
  }

  Widget _buildAllergyDetail(
    BuildContext context,
    StructuredAllergyModel alg,
    bool inBottomSheet,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final colors = _severityColors(colorScheme, alg.severity);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: colors.accent, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                alg.allergenName,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                color: colors.bg,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                alg.severity.code,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: colors.fg,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: colors.bg.withAlpha(110),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colors.accent),
          ),
          child: Text(
            alg.severity.guidance,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          ),
        ),
        const SizedBox(height: 12),
        _detailRow(context, 'SNOMED CT Code', alg.snomedCode),
        _detailRow(context, 'Category', alg.category),
        _detailRow(context, 'Clinical Status', alg.clinicalStatus),
        _detailRow(
          context,
          'Reaction Manifestation',
          alg.reactionManifestation,
        ),
        _detailRow(
          context,
          'Epinephrine Required',
          alg.requiresEpinephrine ? 'YES (Auto-Injector)' : 'No',
        ),
        _detailRow(
          context,
          'AI Triage Guard Terms',
          alg.crossReactivityTokens.isNotEmpty
              ? alg.crossReactivityTokens.join(', ')
              : alg.allergenName.toLowerCase(),
        ),
        if (alg.clinicalNotes.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              alg.clinicalNotes,
              style: TextStyle(
                fontSize: 12,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () {
                final nextStatus = alg.isActive ? 'RESOLVED' : 'ACTIVE';
                ref
                    .read(immunizationAllergyNotifierProvider.notifier)
                    .updateAllergyStatus(alg.id, nextStatus);
                if (inBottomSheet) Navigator.of(context).pop();
                AppFeedback.showSuccess(
                  context,
                  'Updated ${alg.allergenName} status to $nextStatus.',
                );
              },
              icon: const Icon(Icons.sync_rounded, size: 16),
              label: Text(alg.isActive ? 'Mark Resolved' : 'Reactivate'),
            ),
            OutlinedButton.icon(
              onPressed: () {
                ref
                    .read(immunizationAllergyNotifierProvider.notifier)
                    .deleteAllergy(alg.id);
                if (inBottomSheet) Navigator.of(context).pop();
                AppFeedback.showInfo(context, 'Allergy record removed.');
              },
              icon: Icon(
                Icons.delete_outline_rounded,
                size: 16,
                color: colorScheme.error,
              ),
              label: Text('Remove', style: TextStyle(color: colorScheme.error)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _detailRow(BuildContext context, String label, String value) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            flex: 6,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  ({Color accent, Color bg, Color fg}) _severityColors(
    ColorScheme colorScheme,
    AllergySeverity severity,
  ) {
    switch (severity) {
      case AllergySeverity.anaphylaxis:
        return (
          accent: colorScheme.error,
          bg: colorScheme.errorContainer,
          fg: colorScheme.onErrorContainer,
        );
      case AllergySeverity.moderate:
        return (
          accent: colorScheme.tertiary,
          bg: colorScheme.tertiaryContainer,
          fg: colorScheme.onTertiaryContainer,
        );
      case AllergySeverity.mild:
        return (
          accent: colorScheme.secondary,
          bg: colorScheme.secondaryContainer,
          fg: colorScheme.onSecondaryContainer,
        );
    }
  }
}
