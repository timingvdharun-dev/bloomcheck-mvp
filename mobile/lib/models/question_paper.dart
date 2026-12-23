import 'bloom_level.dart';
import 'question.dart';

class BloomDistributionItem {
  const BloomDistributionItem({
    required this.level,
    required this.count,
    required this.actualPercent,
    required this.targetPercent,
  });

  final BloomLevel level;
  final int count;
  final int actualPercent;
  final int targetPercent;

  factory BloomDistributionItem.fromJson(Map<String, dynamic> json) {
    return BloomDistributionItem(
      level: BloomLevel.fromCode(json['level'] as String?),
      count: (json['count'] as num?)?.toInt() ?? 0,
      actualPercent: (json['actualPercent'] as num?)?.toInt() ?? 0,
      targetPercent: (json['targetPercent'] as num?)?.toInt() ?? 0,
    );
  }
}

class PaperMetrics {
  const PaperMetrics({
    required this.totalQuestions,
    required this.totalMarks,
    required this.alignmentScore,
    required this.needsUpgradeCount,
    required this.compliantCount,
    required this.examType,
    required this.distribution,
  });

  final int totalQuestions;
  final int totalMarks;
  final int alignmentScore;
  final int needsUpgradeCount;
  final int compliantCount;
  final String examType;
  final List<BloomDistributionItem> distribution;

  factory PaperMetrics.fromJson(Map<String, dynamic> json) {
    return PaperMetrics(
      totalQuestions: (json['totalQuestions'] as num?)?.toInt() ?? 0,
      totalMarks: (json['totalMarks'] as num?)?.toInt() ?? 0,
      alignmentScore: (json['alignmentScore'] as num?)?.toInt() ?? 0,
      needsUpgradeCount: (json['needsUpgradeCount'] as num?)?.toInt() ?? 0,
      compliantCount: (json['compliantCount'] as num?)?.toInt() ?? 0,
      examType: json['examType'] as String? ?? 'Mid-Sem',
      distribution: (json['distribution'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(BloomDistributionItem.fromJson)
          .toList(),
    );
  }
}

class PaperSummary {
  const PaperSummary({
    required this.id,
    required this.title,
    required this.subject,
    required this.examType,
    required this.status,
    required this.alignmentScore,
    required this.totalQuestions,
    required this.needsUpgradeCount,
  });

  final String id;
  final String title;
  final String subject;
  final String examType;
  final String status;
  final int alignmentScore;
  final int totalQuestions;
  final int needsUpgradeCount;

  factory PaperSummary.fromJson(Map<String, dynamic> json) {
    return PaperSummary(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'Untitled Paper',
      subject: json['subject'] as String? ?? 'General',
      examType: json['examType'] as String? ?? 'Mid-Sem',
      status: json['status'] as String? ?? 'Draft',
      alignmentScore: (json['alignmentScore'] as num?)?.toInt() ?? 0,
      totalQuestions: (json['totalQuestions'] as num?)?.toInt() ?? 0,
      needsUpgradeCount: (json['needsUpgradeCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class QuestionPaper {
  const QuestionPaper({
    required this.id,
    required this.title,
    required this.subject,
    required this.examType,
    required this.status,
    required this.questions,
    required this.metrics,
  });

  final String id;
  final String title;
  final String subject;
  final String examType;
  final String status;
  final List<Question> questions;
  final PaperMetrics metrics;

  factory QuestionPaper.fromJson(Map<String, dynamic> json) {
    return QuestionPaper(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'Untitled Paper',
      subject: json['subject'] as String? ?? 'General',
      examType: json['examType'] as String? ?? 'Mid-Sem',
      status: json['status'] as String? ?? 'Draft',
      questions: (json['questions'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(Question.fromJson)
          .toList(),
      metrics: PaperMetrics.fromJson(
        (json['metrics'] as Map<String, dynamic>?) ?? const {},
      ),
    );
  }

  PaperSummary toSummary() => PaperSummary(
        id: id,
        title: title,
        subject: subject,
        examType: examType,
        status: status,
        alignmentScore: metrics.alignmentScore,
        totalQuestions: metrics.totalQuestions,
        needsUpgradeCount: metrics.needsUpgradeCount,
      );
}
