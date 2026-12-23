/**
 * Bloom's Revised Taxonomy definitions (L1–L6), measurable action verbs,
 * weak/non-measurable verbs, and exam blueprint target distributions.
 */

const BLOOM_LEVELS = [
  {
    id: 'L1',
    rank: 1,
    name: 'Remember',
    shortName: 'Remember',
    description: 'Recall facts, terms, basic concepts, or definitions.',
    colorHex: '#3B82F6',
    verbs: [
      'define', 'list', 'name', 'state', 'identify', 'recall', 'recognize',
      'label', 'match', 'memorize', 'enumerate', 'outline', 'quote', 'repeat',
      'select', 'write', 'mention', 'what is', 'what are', 'who', 'when',
    ],
  },
  {
    id: 'L2',
    rank: 2,
    name: 'Understand',
    shortName: 'Understand',
    description: 'Explain ideas, summarize concepts, or interpret meaning.',
    colorHex: '#14B8A6',
    verbs: [
      'explain', 'describe', 'summarize', 'discuss', 'classify', 'interpret',
      'paraphrase', 'illustrate', 'infer', 'distinguish', 'translate',
      'report', 'restate', 'review', 'give an example', 'short note',
    ],
  },
  {
    id: 'L3',
    rank: 3,
    name: 'Apply',
    shortName: 'Apply',
    description: 'Use information, formulas, or methods in new situations.',
    colorHex: '#22C55E',
    verbs: [
      'apply', 'solve', 'use', 'demonstrate', 'implement', 'calculate',
      'compute', 'construct', 'execute', 'modify', 'operate', 'practice',
      'predict', 'show', 'sketch', 'simulate', 'derive', 'find', 'determine',
    ],
  },
  {
    id: 'L4',
    rank: 4,
    name: 'Analyze',
    shortName: 'Analyze',
    description: 'Break information into parts and examine relationships or causes.',
    colorHex: '#F59E0B',
    verbs: [
      'analyze', 'analyse', 'differentiate', 'compare', 'contrast', 'examine',
      'categorize', 'debug', 'deduce', 'diagram', 'dissect', 'inspect',
      'investigate', 'organize', 'relate', 'separate', 'test', 'trace',
      'troubleshoot', 'break down',
    ],
  },
  {
    id: 'L5',
    rank: 5,
    name: 'Evaluate',
    shortName: 'Evaluate',
    description: 'Justify a stand, critique alternatives, or make reasoned judgments.',
    colorHex: '#8B5CF6',
    verbs: [
      'evaluate', 'justify', 'critique', 'assess', 'judge', 'defend',
      'argue', 'appraise', 'recommend', 'prioritize', 'rank', 'rate',
      'validate', 'verify', 'decide', 'support', 'choose', 'weigh',
    ],
  },
  {
    id: 'L6',
    rank: 6,
    name: 'Create',
    shortName: 'Create',
    description: 'Design, formulate, or build original solutions or architectures.',
    colorHex: '#F43F5E',
    verbs: [
      'create', 'design', 'develop', 'formulate', 'propose', 'architect',
      'build', 'compose', 'devise', 'engineer', 'generate', 'invent',
      'plan', 'produce', 'synthesize', 'construct a new', 'model',
    ],
  },
];

const WEAK_VERBS = [
  'understand', 'know', 'learn', 'appreciate', 'familiarize', 'realize',
  'study', 'become aware', 'be familiar', 'think about', 'cover', 'look at',
  'tell about', 'talk about',
];

const EXAM_BLUEPRINTS = {
  'Mid-Sem': {
    label: 'Mid-Sem Exam',
    target: { L1: 15, L2: 20, L3: 25, L4: 20, L5: 10, L6: 10 },
  },
  'End-Sem': {
    label: 'End-Sem Exam',
    target: { L1: 10, L2: 15, L3: 25, L4: 25, L5: 15, L6: 10 },
  },
  'Quiz / Internal': {
    label: 'Quiz / Internal',
    target: { L1: 25, L2: 30, L3: 25, L4: 15, L5: 5, L6: 0 },
  },
  'Lab / Viva': {
    label: 'Lab / Viva',
    target: { L1: 10, L2: 10, L3: 30, L4: 20, L5: 10, L6: 20 },
  },
};

function getLevelById(id) {
  return BLOOM_LEVELS.find((l) => l.id === id) || BLOOM_LEVELS[0];
}

function getRecommendedLevelForMarks(marks) {
  if (marks <= 2) return 'L1';
  if (marks <= 4) return 'L2';
  if (marks <= 6) return 'L3';
  if (marks <= 10) return 'L4';
  if (marks <= 14) return 'L5';
  return 'L6';
}

module.exports = {
  BLOOM_LEVELS,
  WEAK_VERBS,
  EXAM_BLUEPRINTS,
  getLevelById,
  getRecommendedLevelForMarks,
};
