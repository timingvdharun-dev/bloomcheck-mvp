import 'bloom_level.dart';

class RubricItem {
  const RubricItem({required this.criterion, required this.marks});

  final String criterion;
  final int marks;

  factory RubricItem.fromJson(Map<String, dynamic> json) {
    return RubricItem(
      criterion: json['criterion'] as String? ?? '',
      marks: (json['marks'] as num?)?.toInt() ?? 1,
    );
  }

  Map<String, dynamic> toJson() => {
        'criterion': criterion,
        'marks': marks,
      };
}

class EnhancementSuggestion {
  const EnhancementSuggestion({
    required this.originalText,
    required this.upgradedText,
    required this.fromLevel,
    required this.targetLevel,
    required this.weakVerbs,
    required this.upgradedVerbs,
    required this.rationale,
    required this.coTag,
    required this.rubric,
    required this.source,
  });

  final String originalText;
  final String upgradedText;
  final BloomLevel fromLevel;
  final BloomLevel targetLevel;
  final List<String> weakVerbs;
  final List<String> upgradedVerbs;
  final String rationale;
  final String coTag;
  final List<RubricItem> rubric;
  final String source;

  factory EnhancementSuggestion.fromJson(Map<String, dynamic> json) {
    return EnhancementSuggestion(
      originalText: json['originalText'] as String? ?? '',
      upgradedText: json['upgradedText'] as String? ?? '',
      fromLevel: BloomLevel.fromCode(json['fromLevel'] as String?),
      targetLevel: BloomLevel.fromCode(json['targetLevel'] as String?),
      weakVerbs: (json['weakVerbs'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      upgradedVerbs: (json['upgradedVerbs'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      rationale: json['rationale'] as String? ?? '',
      coTag: json['coTag'] as String? ?? 'CO2',
      rubric: (json['rubric'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(RubricItem.fromJson)
          .toList(),
      source: json['source'] as String? ?? 'rule_engine',
    );
  }

  Map<String, dynamic> toJson() => {
        'originalText': originalText,
        'upgradedText': upgradedText,
        'fromLevel': fromLevel.code,
        'targetLevel': targetLevel.code,
        'weakVerbs': weakVerbs,
        'upgradedVerbs': upgradedVerbs,
        'rationale': rationale,
        'coTag': coTag,
        'rubric': rubric.map((r) => r.toJson()).toList(),
        'source': source,
      };
}

class Question {
  const Question({
    required this.id,
    required this.number,
    required this.originalText,
    required this.text,
    required this.marks,
    required this.bloomLevel,
    required this.isBloomCompliant,
    required this.detectedVerbs,
    required this.weakVerbs,
    required this.recommendedLevel,
    required this.flags,
    required this.needsUpgrade,
    required this.isEnhanced,
    required this.coTag,
    this.enhancement,
    required this.status,
  });

  final String id;
  final int number;
  final String originalText;
  final String text;
  final int marks;
  final BloomLevel bloomLevel;
  final bool isBloomCompliant;
  final List<String> detectedVerbs;
  final List<String> weakVerbs;
  final BloomLevel recommendedLevel;
  final List<String> flags;
  final bool needsUpgrade;
  final bool isEnhanced;
  final String coTag;
  final EnhancementSuggestion? enhancement;
  final String status;

  factory Question.fromJson(Map<String, dynamic> json) {
    return Question(
      id: json['id'] as String? ?? '',
      number: (json['number'] as num?)?.toInt() ?? 1,
      originalText: json['originalText'] as String? ?? json['text'] as String? ?? '',
      text: json['text'] as String? ?? '',
      marks: (json['marks'] as num?)?.toInt() ?? 5,
      bloomLevel: BloomLevel.fromCode(json['bloomLevel'] as String?),
      isBloomCompliant: json['isBloomCompliant'] as bool? ?? false,
      detectedVerbs: (json['detectedVerbs'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      weakVerbs: (json['weakVerbs'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      recommendedLevel: BloomLevel.fromCode(json['recommendedLevel'] as String?),
      flags: (json['flags'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      needsUpgrade: json['needsUpgrade'] as bool? ?? false,
      isEnhanced: json['isEnhanced'] as bool? ?? false,
      coTag: json['coTag'] as String? ?? 'CO1',
      enhancement: json['enhancement'] is Map<String, dynamic>
          ? EnhancementSuggestion.fromJson(
              json['enhancement'] as Map<String, dynamic>,
            )
          : null,
      status: json['status'] as String? ?? 'aligned',
    );
  }

  Question copyWith({
    String? text,
    BloomLevel? bloomLevel,
    bool? needsUpgrade,
    bool? isEnhanced,
    bool? isBloomCompliant,
    List<String>? flags,
    String? coTag,
    EnhancementSuggestion? enhancement,
    String? status,
  }) {
    return Question(
      id: id,
      number: number,
      originalText: originalText,
      text: text ?? this.text,
      marks: marks,
      bloomLevel: bloomLevel ?? this.bloomLevel,
      isBloomCompliant: isBloomCompliant ?? this.isBloomCompliant,
      detectedVerbs: detectedVerbs,
      weakVerbs: weakVerbs,
      recommendedLevel: recommendedLevel,
      flags: flags ?? this.flags,
      needsUpgrade: needsUpgrade ?? this.needsUpgrade,
      isEnhanced: isEnhanced ?? this.isEnhanced,
      coTag: coTag ?? this.coTag,
      enhancement: enhancement ?? this.enhancement,
      status: status ?? this.status,
    );
  }
}
