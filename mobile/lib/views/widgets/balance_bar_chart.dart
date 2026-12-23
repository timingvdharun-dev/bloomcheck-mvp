import 'package:material_ui/material_ui.dart';
import '../../core/theme.dart';
import '../../models/question_paper.dart';

/// Compact L1–L6 bar chart showing actual vs. target Bloom's balance.
class BalanceBarChart extends StatelessWidget {
  const BalanceBarChart({
    super.key,
    required this.distribution,
  });

  final List<BloomDistributionItem> distribution;

  @override
  Widget build(BuildContext context) {
    final maxPercent = distribution.fold<int>(
      30,
      (prev, item) => item.actualPercent > prev
          ? item.actualPercent
          : (item.targetPercent > prev ? item.targetPercent : prev),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Bloom's Balance",
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: BloomTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 76,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: distribution.map((item) {
              final barHeight =
                  ((item.actualPercent / maxPercent) * 52).clamp(4.0, 52.0);
              return Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      width: 12,
                      height: barHeight,
                      decoration: BoxDecoration(
                        color: item.actualPercent == 0
                            ? const Color(0xFFE2E8F0)
                            : item.level.color.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.level.code,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: BloomTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}
