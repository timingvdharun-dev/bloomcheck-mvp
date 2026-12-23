import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/paper_controller.dart';
import '../../core/theme.dart';
import '../../models/bloom_level.dart';

/// Step 4: Paper Ready & Export Report screen with alignment banner, document
/// preview, Rubric & CO-PO toggles, Export and Submit to HOD actions.
class ExportScreen extends StatelessWidget {
  const ExportScreen({super.key});

  Future<void> _showExportModal(BuildContext context) async {
    final controller = context.read<PaperController>();
    final markdown = await controller.generateExportPreview();
    if (!context.mounted) return;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: BloomTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          minChildSize: 0.45,
          maxChildSize: 0.92,
          builder: (_, scrollController) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Exported Paper & Compliance Sheet',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: BloomTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: SingleChildScrollView(
                      controller: scrollController,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: BloomTheme.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: BloomTheme.border),
                        ),
                        child: SelectableText(
                          markdown,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontFamily: 'monospace',
                            height: 1.45,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    child: const Text('Done'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PaperController>(
      builder: (context, controller, _) {
        final paper = controller.activePaper;
        if (paper == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Paper Ready')),
            body: const Center(child: Text('No paper selected.')),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: BloomTheme.afterHighlight,
                  size: 22,
                ),
                const SizedBox(width: 8),
                const Text('Paper Ready'),
              ],
            ),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // Alignment success banner with stacked L1–L6 color bar
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: BloomTheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: BloomTheme.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.verified_rounded,
                            color: BloomTheme.afterHighlight,
                            size: 22,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            "${paper.metrics.alignmentScore}% Bloom's Aligned",
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: BloomTheme.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: Row(
                          children: paper.metrics.distribution.map((item) {
                            final flex =
                                item.count == 0 ? 1 : item.count * 3;
                            return Expanded(
                              flex: flex,
                              child: Container(
                                height: 10,
                                color: item.count == 0
                                    ? const Color(0xFFE2E8F0)
                                    : item.level.color,
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 12,
                        runSpacing: 6,
                        children: BloomLevel.values
                            .map(
                              (lvl) => Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: lvl.color,
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    lvl.code,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: BloomTheme.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Formatted Paper Preview Card
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: BloomTheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: BloomTheme.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${paper.title} · Final',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: BloomTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${paper.subject}  ·  ${paper.metrics.totalQuestions} Questions  ·  ${paper.metrics.totalMarks} Marks',
                        style: const TextStyle(
                          fontSize: 12,
                          color: BloomTheme.textSecondary,
                        ),
                      ),
                      const Divider(height: 22),
                      ...paper.questions.take(4).map(
                            (q) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                'Q${q.number}. ${q.text}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: BloomTheme.textPrimary,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ),
                      if (paper.questions.length > 4)
                        Text(
                          '+ ${paper.questions.length - 4} more questions included in export',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontStyle: FontStyle.italic,
                            color: BloomTheme.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Toggles
                Container(
                  decoration: BoxDecoration(
                    color: BloomTheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: BloomTheme.border),
                  ),
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text(
                          'Include Answer Rubric',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        value: controller.includeRubric,
                        activeThumbColor: Colors.white,
                        activeTrackColor: BloomTheme.primary,
                        onChanged: controller.setIncludeRubric,
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        title: const Text(
                          'Attach CO-PO Summary',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        value: controller.includeCoPo,
                        activeThumbColor: Colors.white,
                        activeTrackColor: BloomTheme.primary,
                        onChanged: controller.setIncludeCoPo,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => _showExportModal(context),
                  child: const Text('Export PDF / Markdown Report'),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () async {
                    final ok = await controller.submitActivePaperToHod();
                    if (ok && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${paper.title} submitted to HOD!'),
                        ),
                      );
                    }
                  },
                  child: Text(
                    paper.status == 'Submitted to HOD'
                        ? 'Submitted to HOD ✓'
                        : 'Submit to HOD',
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
