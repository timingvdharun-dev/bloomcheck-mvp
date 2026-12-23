const crypto = require('node:crypto');
const { db, useMemoryStore } = require('../config/firebase');
const { analyzeQuestion, calculatePaperMetrics } = require('../services/bloomAnalyzer');

const COLLECTION = 'papers';
const memoryPapers = new Map();
let sequence = 3;

function buildSampleQuestions(rawQuestions) {
  return rawQuestions.map((q, idx) =>
    analyzeQuestion({
      id: q.id || `q-${idx + 1}`,
      number: q.number || idx + 1,
      text: q.text,
      marks: q.marks,
      coTag: q.coTag,
    })
  );
}

function ownerKey(ownerId) {
  return crypto.createHash('sha256').update(String(ownerId)).digest('hex').slice(0, 16);
}

function createSeedPapersForOwner(ownerId) {
  const now = new Date().toISOString();
  const suffix = ownerKey(ownerId);
  const cs301Questions = buildSampleQuestions([
    { id: 'q-1', number: 1, text: 'List the four ACID properties of a database transaction.', marks: 2, coTag: 'CO1' },
    { id: 'q-2', number: 2, text: 'Explain the concept of normalization in databases.', marks: 10, coTag: 'CO2' },
    { id: 'q-3', number: 3, text: 'Write a SQL query to find the second highest salary using a subquery.', marks: 5, coTag: 'CO3' },
    { id: 'q-4', number: 4, text: 'Understand B+ tree indexing and tell about its benefits.', marks: 8, coTag: 'CO2' },
    { id: 'q-5', number: 5, text: 'Compare and contrast optimistic and pessimistic concurrency control protocols.', marks: 10, coTag: 'CO4' },
    { id: 'q-6', number: 6, text: 'Evaluate whether NoSQL document stores should replace relational schemas for banking ledgers.', marks: 10, coTag: 'CO5' },
    { id: 'q-7', number: 7, text: 'Know about deadlock prevention techniques.', marks: 6, coTag: 'CO2' },
    { id: 'q-8', number: 8, text: 'Design a normalized ER schema for a university exam scheduling system.', marks: 12, coTag: 'CO5' },
  ]);

  const aiQuestions = buildSampleQuestions([
    { number: 1, text: 'Define heuristic admissibility in informed search algorithms.', marks: 2, coTag: 'CO1' },
    { number: 2, text: 'Summarize the differences between breadth-first search and depth-first search.', marks: 4, coTag: 'CO2' },
    { number: 3, text: 'Apply the A* search algorithm to find the shortest route in the given weighted graph.', marks: 6, coTag: 'CO3' },
    { number: 4, text: 'Analyze how alpha-beta pruning reduces the branching factor in minimax trees.', marks: 8, coTag: 'CO4' },
    { number: 5, text: 'Evaluate the ethical risks of deploying opaque classifiers in medical triage.', marks: 10, coTag: 'CO5' },
    { number: 6, text: 'Design a knowledge representation schema for an autonomous campus shuttle.', marks: 10, coTag: 'CO5' },
  ]);

  const dsQuestions = buildSampleQuestions([
    { number: 1, text: 'State the time complexity of binary search on a sorted array.', marks: 2, coTag: 'CO1' },
    { number: 2, text: 'Explain how a circular queue overcomes linear queue overflow.', marks: 4, coTag: 'CO2' },
    { number: 3, text: 'Apply Dijkstra\'s algorithm starting from node A.', marks: 6, coTag: 'CO3' },
    { number: 4, text: 'Compare merge sort and quicksort for nearly sorted inputs.', marks: 6, coTag: 'CO4' },
  ]);

  return [
    {
      id: `paper-cs301-${suffix}`,
      ownerId,
      title: 'CS301 Mid-Sem Exam',
      subject: 'CS301 · DBMS',
      examType: 'Mid-Sem',
      extractor: 'seed',
      status: 'In Review',
      createdAt: now,
      updatedAt: '2026-12-21T09:30:00Z',
      questions: cs301Questions,
      metrics: calculatePaperMetrics(cs301Questions, 'Mid-Sem'),
    },
    {
      id: `paper-ai204-${suffix}`,
      ownerId,
      title: 'AI Fundamentals',
      subject: 'AI204 · Intro to AI',
      examType: 'Mid-Sem',
      extractor: 'seed',
      status: 'Approved',
      createdAt: now,
      updatedAt: '2026-12-19T14:15:00Z',
      questions: aiQuestions,
      metrics: calculatePaperMetrics(aiQuestions, 'Mid-Sem'),
    },
    {
      id: `paper-ds102-${suffix}`,
      ownerId,
      title: 'Data Structures',
      subject: 'CS102 · DSA',
      examType: 'Quiz / Internal',
      extractor: 'seed',
      status: 'Draft',
      createdAt: now,
      updatedAt: '2026-12-18T11:00:00Z',
      questions: dsQuestions,
      metrics: calculatePaperMetrics(dsQuestions, 'Quiz / Internal'),
    },
  ];
}

function toSummary(p) {
  return {
    id: p.id,
    ownerId: p.ownerId,
    title: p.title,
    subject: p.subject,
    examType: p.examType,
    extractor: p.extractor || 'raw_text',
    status: p.status,
    updatedAt: p.updatedAt,
    alignmentScore: p.metrics.alignmentScore,
    totalQuestions: p.metrics.totalQuestions,
    needsUpgradeCount: p.metrics.needsUpgradeCount,
  };
}

function ensureMemorySeed(ownerId) {
  const existing = [...memoryPapers.values()].some((p) => p.ownerId === ownerId);
  if (!existing) {
    for (const seed of createSeedPapersForOwner(ownerId)) {
      memoryPapers.set(seed.id, seed);
    }
  }
}

async function ensureFirestoreSeed(ownerId) {
  const snap = await db.collection(COLLECTION).where('ownerId', '==', ownerId).limit(1).get();
  if (!snap.empty) return;
  const batch = db.batch();
  for (const seed of createSeedPapersForOwner(ownerId)) {
    batch.set(db.collection(COLLECTION).doc(seed.id), seed);
  }
  await batch.commit();
}

async function listPapers(ownerId) {
  if (useMemoryStore) {
    ensureMemorySeed(ownerId);
    return [...memoryPapers.values()]
      .filter((p) => p.ownerId === ownerId)
      .sort((a, b) => new Date(b.updatedAt) - new Date(a.updatedAt))
      .map(toSummary);
  }

  await ensureFirestoreSeed(ownerId);
  const snap = await db.collection(COLLECTION).where('ownerId', '==', ownerId).get();
  return snap.docs
    .map((doc) => ({ id: doc.id, ...doc.data() }))
    .sort((a, b) => new Date(b.updatedAt) - new Date(a.updatedAt))
    .map(toSummary);
}

async function getPaperById(id, ownerId) {
  if (useMemoryStore) {
    ensureMemorySeed(ownerId);
    const paper = memoryPapers.get(id);
    if (!paper || paper.ownerId !== ownerId) return null;
    return paper;
  }

  const doc = await db.collection(COLLECTION).doc(id).get();
  if (!doc.exists) return null;
  const data = { id: doc.id, ...doc.data() };
  if (data.ownerId !== ownerId) return null;
  return data;
}

async function createPaper({ ownerId, title, subject, examType = 'Mid-Sem', questions, extractor = 'raw_text' }) {
  const id = `paper-${Date.now()}-${sequence++}`;
  const now = new Date().toISOString();
  const metrics = calculatePaperMetrics(questions, examType);
  const paper = {
    id,
    ownerId,
    title: String(title || `${subject || 'Untitled'} Exam`).slice(0, 160),
    subject: String(subject || 'General').slice(0, 100),
    examType,
    extractor,
    status: metrics.needsUpgradeCount === 0 ? 'Ready' : 'In Review',
    createdAt: now,
    updatedAt: now,
    questions,
    metrics,
  };

  if (useMemoryStore) {
    memoryPapers.set(id, paper);
    return paper;
  }

  await db.collection(COLLECTION).doc(id).set(paper);
  return paper;
}

async function updateQuestion(paperId, questionId, patch, ownerId) {
  const paper = await getPaperById(paperId, ownerId);
  if (!paper) return null;

  const idx = paper.questions.findIndex((q) => q.id === questionId);
  if (idx === -1) return null;

  const existing = paper.questions[idx];
  const updatedText = patch.text ?? existing.text;
  const updatedMarks = patch.marks ?? existing.marks;

  const reanalyzed = analyzeQuestion({
    id: existing.id,
    number: existing.number,
    text: updatedText,
    marks: updatedMarks,
    coTag: patch.coTag ?? existing.coTag,
  });

  const updatedQuestion = {
    ...reanalyzed,
    originalText: existing.originalText || existing.text,
    isEnhanced: Boolean(patch.isEnhanced ?? true),
    enhancement: patch.enhancement ?? existing.enhancement,
    bloomLevel: patch.bloomLevel ?? reanalyzed.bloomLevel,
    bloomName: patch.bloomName ?? reanalyzed.bloomName,
    needsUpgrade: patch.isEnhanced ? false : reanalyzed.needsUpgrade,
    isBloomCompliant: patch.isEnhanced ? true : reanalyzed.isBloomCompliant,
    flags: patch.isEnhanced ? [] : reanalyzed.flags,
    status: patch.isEnhanced ? 'enhanced' : reanalyzed.status,
  };

  paper.questions[idx] = updatedQuestion;
  paper.metrics = calculatePaperMetrics(paper.questions, paper.examType);
  paper.status = paper.metrics.needsUpgradeCount === 0 ? 'Ready' : 'In Review';
  paper.updatedAt = new Date().toISOString();

  if (useMemoryStore) {
    memoryPapers.set(paperId, paper);
  } else {
    await db.collection(COLLECTION).doc(paperId).set(paper);
  }

  return { paper, question: updatedQuestion };
}

async function updatePaperStatus(paperId, status, ownerId) {
  const paper = await getPaperById(paperId, ownerId);
  if (!paper) return null;
  paper.status = status;
  paper.updatedAt = new Date().toISOString();

  if (useMemoryStore) {
    memoryPapers.set(paperId, paper);
  } else {
    await db.collection(COLLECTION).doc(paperId).update({
      status: paper.status,
      updatedAt: paper.updatedAt,
    });
  }
  return paper;
}

module.exports = {
  listPapers,
  getPaperById,
  createPaper,
  updateQuestion,
  updatePaperStatus,
};
