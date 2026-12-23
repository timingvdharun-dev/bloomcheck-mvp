import 'package:material_ui/material_ui.dart';

/// Bloom's Revised Taxonomy levels (L1–L6) with consistent pastel badge styling.
enum BloomLevel {
  l1('L1', 'Remember', Color(0xFF2563EB), Color(0xFFDBEAFE),
      'Recall facts, terms, or basic definitions.'),
  l2('L2', 'Understand', Color(0xFF0D9488), Color(0xFFCCFBF1),
      'Explain ideas or summarize concepts.'),
  l3('L3', 'Apply', Color(0xFF16A34A), Color(0xFFDCFCE7),
      'Use knowledge or formulas in new situations.'),
  l4('L4', 'Analyze', Color(0xFFD97706), Color(0xFFFEF3C7),
      'Break down parts and compare relationships.'),
  l5('L5', 'Evaluate', Color(0xFF7C3AED), Color(0xFFEDE9FE),
      'Justify decisions or critique alternatives.'),
  l6('L6', 'Create', Color(0xFFE11D48), Color(0xFFFFE4E6),
      'Design or formulate original solutions.');

  const BloomLevel(
    this.code,
    this.label,
    this.color,
    this.bgColor,
    this.description,
  );

  final String code;
  final String label;
  final Color color;
  final Color bgColor;
  final String description;

  String get badgeText => '$code $label';

  int get rank => index + 1;

  static BloomLevel fromCode(String? code) {
    final upper = (code ?? 'L1').toUpperCase();
    return BloomLevel.values.firstWhere(
      (level) => level.code == upper,
      orElse: () => BloomLevel.l1,
    );
  }
}
