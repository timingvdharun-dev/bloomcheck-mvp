import '../models/bloom_level.dart';
import '../models/question.dart';
import '../models/question_paper.dart';

/// Offline fallback sample data so the UI stays interactive if the backend server is stopped.
class DemoData {
  static List<PaperSummary> get summaries => [
        cs301Paper.toSummary(),
        const PaperSummary(
          id: 'paper-ai204',
          title: 'AI Fundamentals',
          subject: 'AI204 · Intro to AI',
          examType: 'Mid-Sem',
          status: 'Approved',
          alignmentScore: 90,
          totalQuestions: 6,
          needsUpgradeCount: 0,
        ),
        const PaperSummary(
          id: 'paper-ds102',
          title: 'Data Structures',
          subject: 'CS102 · DSA',
          examType: 'Quiz / Internal',
          status: 'Draft',
          alignmentScore: 68,
          totalQuestions: 4,
          needsUpgradeCount: 1,
        ),
      ];

  static QuestionPaper get cs301Paper => const QuestionPaper(
        id: 'paper-cs301',
        title: 'CS301 Mid-Sem Exam',
        subject: 'CS301 · DBMS',
        examType: 'Mid-Sem',
        status: 'In Review',
        questions: [
          Question(
            id: 'q-1',
            number: 1,
            originalText: 'List the four ACID properties of a database transaction.',
            text: 'List the four ACID properties of a database transaction.',
            marks: 2,
            bloomLevel: BloomLevel.l1,
            isBloomCompliant: true,
            detectedVerbs: ['list'],
            weakVerbs: [],
            recommendedLevel: BloomLevel.l1,
            flags: [],
            needsUpgrade: false,
            isEnhanced: false,
            coTag: 'CO1',
            status: 'aligned',
          ),
          Question(
            id: 'q-2',
            number: 2,
            originalText: 'Explain the concept of normalization in databases.',
            text: 'Explain the concept of normalization in databases.',
            marks: 10,
            bloomLevel: BloomLevel.l2,
            isBloomCompliant: true,
            detectedVerbs: ['explain'],
            weakVerbs: ['explain'],
            recommendedLevel: BloomLevel.l4,
            flags: ['Level L2 is too low for 10 marks (target L4+)'],
            needsUpgrade: true,
            isEnhanced: false,
            coTag: 'CO2',
            status: 'needs_upgrade',
          ),
          Question(
            id: 'q-3',
            number: 3,
            originalText:
                'Know about deadlock prevention techniques in concurrent transactions.',
            text:
                'Know about deadlock prevention techniques in concurrent transactions.',
            marks: 6,
            bloomLevel: BloomLevel.l1,
            isBloomCompliant: false,
            detectedVerbs: ['know'],
            weakVerbs: ['know'],
            recommendedLevel: BloomLevel.l4,
            flags: ['Uses vague verb: "know"'],
            needsUpgrade: true,
            isEnhanced: false,
            coTag: 'CO2',
            status: 'needs_upgrade',
          ),
          Question(
            id: 'q-4',
            number: 4,
            originalText:
                'Compare and contrast optimistic and pessimistic concurrency control protocols.',
            text:
                'Compare and contrast optimistic and pessimistic concurrency control protocols.',
            marks: 10,
            bloomLevel: BloomLevel.l4,
            isBloomCompliant: true,
            detectedVerbs: ['compare', 'contrast'],
            weakVerbs: [],
            recommendedLevel: BloomLevel.l4,
            flags: [],
            needsUpgrade: false,
            isEnhanced: false,
            coTag: 'CO4',
            status: 'aligned',
          ),
          Question(
            id: 'q-5',
            number: 5,
            originalText:
                'Evaluate whether NoSQL stores should replace relational schemas for banking ledgers.',
            text:
                'Evaluate whether NoSQL stores should replace relational schemas for banking ledgers.',
            marks: 10,
            bloomLevel: BloomLevel.l5,
            isBloomCompliant: true,
            detectedVerbs: ['evaluate'],
            weakVerbs: [],
            recommendedLevel: BloomLevel.l5,
            flags: [],
            needsUpgrade: false,
            isEnhanced: false,
            coTag: 'CO5',
            status: 'aligned',
          ),
          Question(
            id: 'q-6',
            number: 6,
            originalText:
                'Design a normalized ER schema for a university exam scheduling system.',
            text:
                'Design a normalized ER schema for a university exam scheduling system.',
            marks: 12,
            bloomLevel: BloomLevel.l6,
            isBloomCompliant: true,
            detectedVerbs: ['design'],
            weakVerbs: [],
            recommendedLevel: BloomLevel.l6,
            flags: [],
            needsUpgrade: false,
            isEnhanced: false,
            coTag: 'CO5',
            status: 'aligned',
          ),
        ],
        metrics: PaperMetrics(
          totalQuestions: 6,
          totalMarks: 50,
          alignmentScore: 72,
          needsUpgradeCount: 2,
          compliantCount: 5,
          examType: 'Mid-Sem',
          distribution: [
            BloomDistributionItem(
              level: BloomLevel.l1,
              count: 2,
              actualPercent: 33,
              targetPercent: 15,
            ),
            BloomDistributionItem(
              level: BloomLevel.l2,
              count: 1,
              actualPercent: 17,
              targetPercent: 20,
            ),
            BloomDistributionItem(
              level: BloomLevel.l3,
              count: 0,
              actualPercent: 0,
              targetPercent: 25,
            ),
            BloomDistributionItem(
              level: BloomLevel.l4,
              count: 1,
              actualPercent: 17,
              targetPercent: 20,
            ),
            BloomDistributionItem(
              level: BloomLevel.l5,
              count: 1,
              actualPercent: 17,
              targetPercent: 10,
            ),
            BloomDistributionItem(
              level: BloomLevel.l6,
              count: 1,
              actualPercent: 17,
              targetPercent: 10,
            ),
          ],
        ),
      );

  static EnhancementSuggestion localEnhance({
    required String text,
    required BloomLevel currentLevel,
    required BloomLevel targetLevel,
    required int marks,
    int variant = 0,
  }) {
    final upgraded = variant.isEven
        ? 'Analyze a real-world scenario for "${text.replaceAll(RegExp(r'^(explain|know about|define|list|understand)\s+', caseSensitive: false), '').replaceAll('.', '')}", differentiate between key trade-offs, and justify your decomposition.'
        : 'Compare and contrast alternative approaches to "${text.replaceAll(RegExp(r'^(explain|know about|define|list|understand)\s+', caseSensitive: false), '').replaceAll('.', '')}", then evaluate the best choice for constraints.';

    return EnhancementSuggestion(
      originalText: text,
      upgradedText: upgraded,
      fromLevel: currentLevel,
      targetLevel: targetLevel,
      weakVerbs: const ['Explain', 'Know'],
      upgradedVerbs: variant.isEven
          ? const ['Analyze', 'differentiate', 'justify']
          : const ['Compare', 'contrast', 'evaluate'],
      rationale:
          'Matches $marks-mark weightage & upgrades to ${targetLevel.badgeText}.',
      coTag: 'CO${(targetLevel.rank).clamp(1, 5)}',
      rubric: [
        RubricItem(
          criterion: 'Conceptual accuracy',
          marks: (marks * 0.3).round().clamp(1, marks),
        ),
        RubricItem(
          criterion: '${targetLevel.label}-level reasoning',
          marks: (marks * 0.4).round().clamp(1, marks),
        ),
        RubricItem(
          criterion: 'Example & justification',
          marks: (marks - (marks * 0.3).round() - (marks * 0.4).round())
              .clamp(1, marks),
        ),
      ],
      source: 'offline_demo',
    );
  }
}
