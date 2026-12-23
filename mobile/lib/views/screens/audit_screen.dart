import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/enhance_controller.dart';
import '../../controllers/paper_controller.dart';
import '../../core/theme.dart';
import '../../models/question.dart';
import '../widgets/alignment_ring.dart';
import '../widgets/balance_bar_chart.dart';
import '../widgets/bloom_badge.dart';
import 'enhance_screen.dart';
import 'export_screen.dart';

/// Step 2: Bloom's Audit overview with alignment ring, L1–L6 balance chart,
/// filter pills, and question cards flagging items that need upgrading.
class AuditScreen extends StatelessWidget {
  const AuditScreen({super.key});

  void _openEnhance(BuildContext context, Question question, String subject) {
    context.read<EnhanceController>().startEnhancement(
          question,
          subject: subject,
        );
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const EnhanceScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PaperController>(
      builder: (context, controller, _) {
        final paper = controller.activePaper;
        if (paper == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Audit Overview')),
            body: const Center(child: Text('No paper selected.')),
          );
        }

        final questions = controller.filteredQuestions;
        final needsUpgradeCount = paper.metrics.needsUpgradeCount;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Audit Overview'),
            actions: [
              TextButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const ExportScreen()),
                  );
                },
                icon: const Icon(Icons.ios_share_rounded, size: 18),
                label: const Text('Export'),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // Summary Score + Balance Bar Chart Card
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: BloomTheme.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: BloomTheme.border),
                  ),
                  child: Row(
                    children: [
                      AlignmentRing(score: paper.metrics.alignmentScore),
                      const SizedBox(width: 20),
                      Expanded(
                        child: BalanceBarChart(
                          distribution: paper.metrics.distribution,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Filter Pills
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterChipButton(
                        label: 'Needs Upgrade ($needsUpgradeCount)',
                        selected:
                            controller.activeFilter == QuestionFilter.needsUpgrade,
                        onTap: () =>
                            controller.setFilter(QuestionFilter.needsUpgrade),
                      ),
                      const SizedBox(width: 8),
                      _FilterChipButton(
                        label: 'All (${paper.questions.length})',
                        selected: controller.activeFilter == QuestionFilter.all,
                        onTap: () => controller.setFilter(QuestionFilter.all),
                      ),
                      const SizedBox(width: 8),
                      _FilterChipButton(
                        label: 'L1–L2',
                        selected:
                            controller.activeFilter == QuestionFilter.lowerOrder,
                        onTap: () =>
                            controller.setFilter(QuestionFilter.lowerOrder),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Question List Cards
                ...questions.map(
                  (q) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _QuestionAuditCard(
                      question: q,
                      onUpgradeTap: () => _openEnhance(context, q, paper.subject),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ExportScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.check_circle_outline_rounded),
                  label: Text(
                    needsUpgradeCount == 0
                        ? 'Proceed to Export Paper'
                        : 'Preview & Export Report',
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: BloomTheme.primary,
      backgroundColor: BloomTheme.surface,
      showCheckmark: false,
      labelStyle: TextStyle(
        color: selected ? Colors.white : BloomTheme.textPrimary,
        fontWeight: FontWeight.w600,
        fontSize: 13,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: BorderSide(
          color: selected ? BloomTheme.primary : BloomTheme.border,
        ),
      ),
    );
  }
}

class _QuestionAuditCard extends StatelessWidget {
  const _QuestionAuditCard({
    required this.question,
    required this.onUpgradeTap,
  });

  final Question question;
  final VoidCallback onUpgradeTap;

  @override
  Widget build(BuildContext context) {
    final flagged = question.needsUpgrade;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: flagged ? BloomTheme.warningBg : BloomTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: flagged ? BloomTheme.warningBorder : BloomTheme.border,
          width: flagged ? 1.4 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Q${question.number}. ${question.text}',
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: BloomTheme.textPrimary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              BloomBadge(level: question.bloomLevel),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${question.marks} Marks · ${question.coTag}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: BloomTheme.textSecondary,
                  ),
                ),
              ),
              if (question.isEnhanced)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: BloomTheme.afterBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'Upgraded',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: BloomTheme.afterHighlight,
                    ),
                  ),
                ),
            ],
          ),
          if (flagged) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      question.flags.isNotEmpty
                          ? question.flags.first
                          : 'Needs Upgrade',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: BloomTheme.warningText,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: onUpgradeTap,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('Upgrade'),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onUpgradeTap,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Enhance further →'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
