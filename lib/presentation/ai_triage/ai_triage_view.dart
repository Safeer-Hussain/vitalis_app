import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/app_feedback.dart';
import '../immunizations/immunization_allergy_notifier.dart';
import '../immunizations/immunization_allergy_view.dart';
import 'ai_triage_notifier.dart';
import 'widgets/slm_runtime_inspector_modal.dart';
import 'widgets/triage_chat_bubble.dart';
import 'widgets/triage_shortcut_chips.dart';

class AiClinicalTriageView extends ConsumerStatefulWidget {
  const AiClinicalTriageView({super.key});

  @override
  ConsumerState<AiClinicalTriageView> createState() =>
      _AiClinicalTriageViewState();
}

class _AiClinicalTriageViewState extends ConsumerState<AiClinicalTriageView> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _sendMessage(String text) {
    if (text.trim().isEmpty) return;
    _inputController.clear();
    ref.read(aiTriageNotifierProvider.notifier).sendPrompt(text);
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final state = ref.watch(aiTriageNotifierProvider);
    final allergyState = ref.watch(immunizationAllergyNotifierProvider);

    return Scaffold(
      resizeToAvoidBottomInset: true,
      floatingActionButton: FloatingActionButton.small(
        heroTag: 'fab_ai_triage_clear',
        tooltip: 'Clear Triage History',
        onPressed: () {
          ref.read(aiTriageNotifierProvider.notifier).clearHistory();
          AppFeedback.showInfo(context, 'Triage chat history cleared.');
        },
        child: const Icon(Icons.delete_sweep_rounded),
      ),
      body: Column(
        children: [
          // Gemma SLM Runtime & Clinical Context Banner
          InkWell(
            onTap: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => const SlmRuntimeInspectorModal(),
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainer,
                border: Border(
                  bottom: BorderSide(color: colorScheme.outlineVariant),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.memory_rounded,
                    size: 16,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Gemma 2B (${state.slmMetrics.activeDelegate} • ${state.slmMetrics.timeToFirstTokenMs}ms TTFT) • Zero-Network Air-Gapped',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'SLM RUNTIME',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Active Allergy Safety Guard Banner
          if (allergyState.activeAllergiesCount > 0)
            InkWell(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        const ImmunizationAllergyView(initialTab: 1),
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: allergyState.anaphylaxisCount > 0
                      ? colorScheme.errorContainer.withAlpha(110)
                      : colorScheme.tertiaryContainer.withAlpha(110),
                  border: Border(
                    bottom: BorderSide(color: colorScheme.outlineVariant),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.health_and_safety_rounded,
                      size: 14,
                      color: allergyState.anaphylaxisCount > 0
                          ? colorScheme.error
                          : colorScheme.tertiary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        allergyState.anaphylaxisCount > 0
                            ? 'Allergy Guard Active: ${allergyState.anaphylaxisCount} Anaphylactic, ${allergyState.activeAllergiesCount} Total Active'
                            : 'Allergy Guard Active: ${allergyState.activeAllergiesCount} Documented Sensitivities',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 16,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),

          // Messages View
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              itemCount: state.messages.length,
              itemBuilder: (context, index) {
                return TriageChatBubble(message: state.messages[index]);
              },
            ),
          ),

          // Correlation Progress Indicator
          if (state.isCorrelating)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: colorScheme.surfaceContainerLowest,
              child: Row(
                children: [
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Correlating vital trends, lab biomarkers & active prescriptions...',
                      style: TextStyle(
                        fontSize: 11,
                        fontStyle: FontStyle.italic,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // One-tap prompt shortcuts
          TriageShortcutChips(
            onShortcutTap: _sendMessage,
            isStreaming: state.isStreaming,
          ),

          // Bottom Input Bar (Safety rule: reliance on Scaffold resizeToAvoidBottomInset + SafeArea(top: false))
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainer,
                border: Border(
                  top: BorderSide(color: colorScheme.outlineVariant),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputController,
                      enabled: !state.isStreaming,
                      decoration: InputDecoration(
                        hintText: state.isStreaming
                            ? 'Evaluating differential diagnosis...'
                            : 'Describe clinical symptoms or select quick action...',
                        hintStyle: TextStyle(
                          fontSize: 13,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        isDense: true,
                      ),
                      onSubmitted: _sendMessage,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: colorScheme.primary,
                      foregroundColor: colorScheme.onPrimary,
                    ),
                    icon: state.isStreaming
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: colorScheme.onPrimary,
                            ),
                          )
                        : const Icon(Icons.arrow_upward_rounded, size: 20),
                    onPressed: state.isStreaming
                        ? null
                        : () => _sendMessage(_inputController.text),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
