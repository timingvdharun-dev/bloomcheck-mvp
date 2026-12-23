import 'package:material_ui/material_ui.dart';
import '../../models/bloom_level.dart';

class BloomBadge extends StatelessWidget {
  const BloomBadge({
    super.key,
    required this.level,
    this.compact = false,
  });

  final BloomLevel level;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: level.bgColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        level.badgeText,
        style: TextStyle(
          color: level.color,
          fontSize: compact ? 11 : 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
