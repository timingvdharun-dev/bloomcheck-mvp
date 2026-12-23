import 'package:material_ui/material_ui.dart';
import '../../core/theme.dart';

/// Highlights specific Bloom's action verbs inline inside Before/After cards.
class HighlightedText extends StatelessWidget {
  const HighlightedText({
    super.key,
    required this.text,
    required this.keywords,
    required this.highlightColor,
  });

  final String text;
  final List<String> keywords;
  final Color highlightColor;

  @override
  Widget build(BuildContext context) {
    if (keywords.isEmpty || text.isEmpty) {
      return Text(
        text,
        style: const TextStyle(
          fontSize: 14.5,
          height: 1.45,
          color: BloomTheme.textPrimary,
        ),
      );
    }

    final escaped = keywords
        .where((k) => k.trim().isNotEmpty)
        .map((k) => RegExp.escape(k.trim()))
        .toList();
    if (escaped.isEmpty) {
      return Text(text);
    }

    final regex = RegExp('\\b(${escaped.join('|')})\\b', caseSensitive: false);
    final spans = <TextSpan>[];
    var lastEnd = 0;

    for (final match in regex.allMatches(text)) {
      if (match.start > lastEnd) {
        spans.add(TextSpan(text: text.substring(lastEnd, match.start)));
      }
      spans.add(
        TextSpan(
          text: text.substring(match.start, match.end),
          style: TextStyle(
            color: highlightColor,
            fontWeight: FontWeight.w700,
            decoration: TextDecoration.underline,
            decorationColor: highlightColor.withValues(alpha: 0.35),
          ),
        ),
      );
      lastEnd = match.end;
    }

    if (lastEnd < text.length) {
      spans.add(TextSpan(text: text.substring(lastEnd)));
    }

    return RichText(
      text: TextSpan(
        style: const TextStyle(
          fontSize: 14.5,
          height: 1.45,
          color: BloomTheme.textPrimary,
        ),
        children: spans,
      ),
    );
  }
}
