const {
  BLOOM_LEVELS,
  WEAK_VERBS,
  EXAM_BLUEPRINTS,
  getLevelById,
  getRecommendedLevelForMarks,
} = require('../config/bloomTaxonomy');

/**
 * Finds matching action verbs in a question string.
 * Longer multi-word phrases are checked first so "what is" matches cleanly.
 */
function findMatchingVerbs(text, verbList) {
  const lower = text.toLowerCase();
  const matches = [];
  const sorted = [...verbList].sort((a, b) => b.length - a.length);
  for (const verb of sorted) {
    const escaped = verb.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
    const regex = new RegExp(`\\b${escaped}\\b`, 'i');
    if (regex.test(lower) && !matches.some((m) => m.includes(verb))) {
      matches.push(verb);
    }
  }
  return matches;
}

/**
 * Classifies a single question against Bloom's Taxonomy and checks quality/marks alignment.
 */
function analyzeQuestion({ id, number, text, marks = 5, coTag = null }) {
  const cleanText = String(text || '').trim();
  const numericMarks = Math.max(1, Number(marks) || 5);
  const weakVerbs = findMatchingVerbs(cleanText, WEAK_VERBS);

  // Score each Bloom's level by action verbs found (prioritizing higher levels and leading verbs)
  let bestLevel = null;
  let bestScore = -1;
  let detectedVerbs = [];
  const lower = cleanText.toLowerCase();

  for (const level of BLOOM_LEVELS) {
    const hits = findMatchingVerbs(cleanText, level.verbs);
    if (hits.length === 0) continue;

    // Leading verb bonus (action verb in first 35 characters)
    const leadingBonus = hits.some((v) => lower.indexOf(v) < 35) ? 2 : 0;
    const score = hits.length + leadingBonus + level.rank * 0.25;

    if (score > bestScore) {
      bestScore = score;
      bestLevel = level;
      detectedVerbs = hits;
    }
  }

  const isBloomCompliant = bestLevel !== null && weakVerbs.length === 0;
  const effectiveLevel = bestLevel || getLevelById('L1');
  const recommendedLevelId = getRecommendedLevelForMarks(numericMarks);
  const recommendedLevel = getLevelById(recommendedLevelId);

  const flags = [];
  if (!bestLevel) {
    flags.push('No measurable Bloom\'s action verb detected');
  }
  if (weakVerbs.length > 0) {
    flags.push(`Uses vague verb: "${weakVerbs[0]}"`);
  }
  if (effectiveLevel.rank < recommendedLevel.rank - 1 || (numericMarks >= 8 && effectiveLevel.rank <= 2)) {
    flags.push(`Level ${effectiveLevel.id} is too low for ${numericMarks} marks (target ${recommendedLevel.id}+)`);
  }
  if (cleanText.split(/\s+/).length < 5) {
    flags.push('Question prompt is too brief / underspecified');
  }

  const needsUpgrade = flags.length > 0;
  const assignedCo = coTag || `CO${Math.min(5, Math.max(1, Math.ceil(effectiveLevel.rank / 1.2)))}`;

  return {
    id: id || `q-${number}`,
    number: Number(number) || 1,
    originalText: cleanText,
    text: cleanText,
    marks: numericMarks,
    bloomLevel: effectiveLevel.id,
    bloomName: effectiveLevel.name,
    isBloomCompliant,
    detectedVerbs: detectedVerbs.length > 0 ? detectedVerbs : weakVerbs,
    weakVerbs,
    recommendedLevel: needsUpgrade
      ? recommendedLevel.rank > effectiveLevel.rank
        ? recommendedLevel.id
        : 'L4'
      : effectiveLevel.id,
    flags,
    needsUpgrade,
    isEnhanced: false,
    coTag: assignedCo,
    enhancement: null,
    status: needsUpgrade ? 'needs_upgrade' : 'aligned',
  };
}

/**
 * Strips leading question verbs cleanly so upgraded prompts read naturally.
 */
function extractTopic(questionText) {
  let topic = String(questionText || '').trim().replace(/[?.!]+$/, '');
  const leadingVerbPatterns = [
    /^(briefly\s+)?(define|list|name|state|identify|recall|explain|describe|summarize|discuss|write\s+(a\s+)?short\s+note\s+on|tell\s+about|talk\s+about|what\s+is|what\s+are|know\s+about|understand|learn|outline|mention)\s+(the\s+)?(concept\s+of\s+)?/i,
  ];
  for (const pattern of leadingVerbPatterns) {
    topic = topic.replace(pattern, '');
  }
  return topic.trim() || questionText.trim();
}

/**
 * Generates a structured Bloom's Taxonomy upgrade for a question using curated templates.
 */
function enhanceQuestionRuleBased({ text, currentLevel, targetLevel, marks = 10, variant = 0 }) {
  const target = getLevelById(targetLevel || getRecommendedLevelForMarks(marks));
  const topic = extractTopic(text);
  const coTag = `CO${Math.min(5, Math.max(1, Math.ceil(target.rank / 1.2)))}`;

  const templates = {
    L1: [
      {
        text: `Identify and state the key principles of ${topic}.`,
        verbs: ['Identify', 'state'],
      },
      {
        text: `List the essential components involved in ${topic} with brief definitions.`,
        verbs: ['List'],
      },
    ],
    L2: [
      {
        text: `Explain ${topic} in your own words and illustrate it with a concise example.`,
        verbs: ['Explain', 'illustrate'],
      },
      {
        text: `Summarize the core mechanism of ${topic} and classify its primary types.`,
        verbs: ['Summarize', 'classify'],
      },
    ],
    L3: [
      {
        text: `Apply the principles of ${topic} to solve a practical real-world scenario and demonstrate each step.`,
        verbs: ['Apply', 'solve', 'demonstrate'],
      },
      {
        text: `Use ${topic} on a concrete sample dataset to compute the outcome and show your working clearly.`,
        verbs: ['Use', 'compute', 'show'],
      },
    ],
    L4: [
      {
        text: `Analyze a real-world scenario involving ${topic}, differentiate between its key trade-offs, and justify your breakdown.`,
        verbs: ['Analyze', 'differentiate', 'justify'],
      },
      {
        text: `Compare and contrast alternative approaches to ${topic}, then examine how failure conditions affect the outcome.`,
        verbs: ['Compare', 'contrast', 'examine'],
      },
    ],
    L5: [
      {
        text: `Evaluate the effectiveness of ${topic} in a production system, critique two limitations, and justify an improved recommendation.`,
        verbs: ['Evaluate', 'critique', 'justify'],
      },
      {
        text: `Assess competing strategies for ${topic} against performance and maintainability criteria, and defend your final choice.`,
        verbs: ['Assess', 'defend'],
      },
    ],
    L6: [
      {
        text: `Design a complete solution architecture utilizing ${topic}, formulate measurable constraints, and propose a validation plan.`,
        verbs: ['Design', 'formulate', 'propose'],
      },
      {
        text: `Develop an original framework based on ${topic} to address an emerging domain problem and construct its workflow model.`,
        verbs: ['Develop', 'construct'],
      },
    ],
  };

  const choices = templates[target.id] || templates.L4;
  const chosen = choices[Math.abs(Number(variant) || 0) % choices.length];
  const current = getLevelById(currentLevel || 'L2');

  const rubric = [
    { criterion: 'Conceptual accuracy & domain terminology', marks: Math.max(1, Math.round(marks * 0.3)) },
    { criterion: `${target.name}-level reasoning (${chosen.verbs.join(', ')})`, marks: Math.max(1, Math.round(marks * 0.4)) },
    { criterion: 'Supporting example, justification, or structure', marks: Math.max(1, marks - Math.round(marks * 0.3) - Math.round(marks * 0.4)) },
  ];

  return {
    originalText: text,
    upgradedText: chosen.text,
    fromLevel: current.id,
    targetLevel: target.id,
    targetLevelName: target.name,
    weakVerbs: findMatchingVerbs(text, [...WEAK_VERBS, ...current.verbs]).slice(0, 2),
    upgradedVerbs: chosen.verbs,
    rationale: `Upgraded from ${current.id} (${current.name}) to ${target.id} (${target.name}) with measurable verbs to match ${marks}-mark weightage & ${coTag}.`,
    coTag,
    rubric,
    source: 'rule_engine',
  };
}

/**
 * Computes Bloom's distribution, target comparison, and overall alignment score (0–100).
 */
function calculatePaperMetrics(questions, examType = 'Mid-Sem') {
  const blueprint = EXAM_BLUEPRINTS[examType] || EXAM_BLUEPRINTS['Mid-Sem'];
  const totalQuestions = questions.length;
  const totalMarks = questions.reduce((sum, q) => sum + (Number(q.marks) || 0), 0);

  const counts = { L1: 0, L2: 0, L3: 0, L4: 0, L5: 0, L6: 0 };
  for (const q of questions) {
    if (counts[q.bloomLevel] !== undefined) {
      counts[q.bloomLevel] += 1;
    }
  }

  const distribution = BLOOM_LEVELS.map((level) => {
    const count = counts[level.id] || 0;
    const actualPercent = totalQuestions > 0 ? Math.round((count / totalQuestions) * 100) : 0;
    const targetPercent = blueprint.target[level.id] ?? 0;
    return {
      level: level.id,
      name: level.name,
      count,
      actualPercent,
      targetPercent,
      colorHex: level.colorHex,
    };
  });

  if (totalQuestions === 0) {
    return {
      totalQuestions: 0,
      totalMarks: 0,
      alignmentScore: 0,
      needsUpgradeCount: 0,
      compliantCount: 0,
      examType,
      distribution,
    };
  }

  const needsUpgradeCount = questions.filter((q) => q.needsUpgrade).length;
  const compliantCount = questions.filter((q) => q.isBloomCompliant).length;

  // 65% weight on individual question compliance/alignment + 35% weight on balance vs target blueprint
  const questionQualityRatio = (totalQuestions - needsUpgradeCount) / totalQuestions;
  const totalDeviation = distribution.reduce(
    (sum, d) => sum + Math.abs(d.actualPercent - d.targetPercent),
    0
  );
  const balanceScore = Math.max(0, 1 - totalDeviation / 200);
  const alignmentScore = Math.min(100, Math.round(questionQualityRatio * 65 + balanceScore * 35));

  return {
    totalQuestions,
    totalMarks,
    alignmentScore,
    needsUpgradeCount,
    compliantCount,
    examType,
    distribution,
  };
}

module.exports = {
  analyzeQuestion,
  enhanceQuestionRuleBased,
  calculatePaperMetrics,
  findMatchingVerbs,
};
