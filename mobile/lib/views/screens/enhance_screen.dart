import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/enhance_controller.dart';
import '../../controllers/paper_controller.dart';
import '../../core/theme.dart';
import '../../models/bloom_level.dart';
import '../widgets/bloom_badge.dart';
import '../widgets/highlighted_text.dart';

/// Step 3: AI Enhance screen showing Before vs. After diff cards with highlighted
/// weak/measurable action verbs and Edit / Retry / Accept actions.
class EnhanceScreen extends StatelessWidget {
  const EnhanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<EnhanceController>(
      builder: (context, enhanceCtrl, _) {
        final question = enhanceCtrl.question;
        if (question == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Enhance Question')),
            body: const Center(child: Text('No question selected.')),
          );
        }

        final suggestion = enhanceCtrl.suggestion;

        return Scaffold(
          appBar: AppBar(
            title: Text('Enhance Q${question.number} · ${question.marks} Marks'),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // Level transition header pills
                Row(
                  children: [
                    BloomBadge(level: question.bloomLevel),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 10),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        size: 18,
                        color: BloomTheme.textSecondary,
                      ),
                    ),
                    BloomBadge(level: enhanceCtrl.targetLevel),
                  ],
                ),
                const SizedBox(height: 12),
                // Target level selector chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: BloomLevel.values.map((level) {
                      final selected = level == enhanceCtrl.targetLevel;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(level.code),
                          selected: selected,
                          showCheckmark: false,
                          onSelected: (_) => enhanceCtrl.setTargetLevel(level),
                          selectedColor: level.color,
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : level.color,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                          backgroundColor: level.bgColor.withValues(alpha: 0.45),
                          side: BorderSide.none,
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 18),
                // BEFORE card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: BloomTheme.beforeBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: BloomTheme.beforeBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'BEFORE',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                          color: BloomTheme.beforeHighlight,
                        ),
                      ),
                      const SizedBox(height: 8),
                      HighlightedText(
                        text: question.originalText,
                        keywords: suggestion?.weakVerbs ?? question.detectedVerbs,
                        highlightColor: BloomTheme.beforeHighlight,
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Column(
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        color: BloomTheme.textSecondary,
                        size: 24,
                      ),
                      Icon(
                        Icons.arrow_downward_rounded,
                        color: BloomTheme.textSecondary,
                        size: 18,
                      ),
                    ],
                  ),
                ),
                // AFTER · AI UPGRADED card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: BloomTheme.afterBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: BloomTheme.afterBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'AFTER · AI UPGRADED',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                              color: BloomTheme.afterHighlight,
                            ),
                          ),
                          const Spacer(),
                          if (suggestion?.source == 'gemini_ai')
                            const Text(
                              'Gemini AI',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: BloomTheme.afterHighlight,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (enhanceCtrl.isGenerating)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 18),
                          child: Center(
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                            ),
                          ),
                        )
                      else if (enhanceCtrl.isEditing)
                        TextFormField(
                          initialValue: enhanceCtrl.activeUpgradedText,
                          maxLines: 4,
                          onChanged: enhanceCtrl.updateEditedText,
                          decoration: const InputDecoration(
                            hintText: 'Customize the upgraded question...',
                            fillColor: Colors.white,
                          ),
                        )
                      else
                        HighlightedText(
                          text: enhanceCtrl.activeUpgradedText,
                          keywords: suggestion?.upgradedVerbs ?? const [],
                          highlightColor: BloomTheme.afterHighlight,
                        ),
                    ],
                  ),
                ),
                if (suggestion != null && !enhanceCtrl.isGenerating) ...[
                  const SizedBox(height: 12),
                  Text(
                    suggestion.rationale,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: BloomTheme.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  if (suggestion.rubric.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: BloomTheme.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: BloomTheme.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Suggested Marking Rubric',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: BloomTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...suggestion.rubric.map(
                            (r) => Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '• ${r.criterion}',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: BloomTheme.textSecondary,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${r.marks}m',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: BloomTheme.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
                const SizedBox(height: 24),
                // Bottom Actions: Edit · Retry · Accept
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: enhanceCtrl.isGenerating
                            ? null
                            : enhanceCtrl.toggleEditMode,
                        child: Text(enhanceCtrl.isEditing ? 'Done' : 'Edit'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: enhanceCtrl.isGenerating
                            ? null
                            : enhanceCtrl.regenerate,
                        child: const Text('Retry'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: enhanceCtrl.isGenerating
                            ? null
                            : () async {
                                final ok = await context
                                    .read<PaperController>()
                                    .applyQuestionUpdate(
                                      questionId: question.id,
                                      upgradedText:
                                          enhanceCtrl.activeUpgradedText.trim(),
                                      targetLevel: enhanceCtrl.targetLevel,
                                      coTag: suggestion?.coTag ?? question.coTag,
                                      enhancement: suggestion,
                                    );
                                if (ok && context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Q${question.number} upgraded to ${enhanceCtrl.targetLevel.badgeText}',
                                      ),
                                    ),
                                  );
                                  Navigator.of(context).pop();
                                }
                              },
                        child: const Text('Accept'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
