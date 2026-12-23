const { BLOOM_LEVELS, EXAM_BLUEPRINTS, getLevelById } = require('../config/bloomTaxonomy');
const paperStore = require('../models/paperStore');
const { analyzeQuestion } = require('../services/bloomAnalyzer');
const { extractQuestionsWithAI, enhanceQuestion } = require('../services/aiService');
const { parseQuestionsFromText, extractTextFromFile } = require('../services/paperParser');

/**
 * MVC Controller for BloomCheck REST API endpoints (Firestore + Firebase Auth scoped).
 */

function getTaxonomyMetadata(_req, res) {
  res.json({
    levels: BLOOM_LEVELS,
    blueprints: EXAM_BLUEPRINTS,
    aiEnabled: Boolean(process.env.GEMINI_API_KEY),
  });
}

async function getAllPapers(req, res) {
  try {
    const papers = await paperStore.listPapers(req.user.uid);
    return res.json({ papers });
  } catch (err) {
    console.error('[paperController.getAllPapers]', err);
    return res.status(500).json({ error: 'Failed to load papers.' });
  }
}

async function getPaper(req, res) {
  try {
    const paper = await paperStore.getPaperById(req.params.id, req.user.uid);
    if (!paper) {
      return res.status(404).json({ error: 'Question paper not found' });
    }
    return res.json(paper);
  } catch (err) {
    console.error('[paperController.getPaper]', err);
    return res.status(500).json({ error: 'Failed to load question paper.' });
  }
}

async function uploadAndAuditPaper(req, res) {
  try {
    const title = req.body.title || req.file?.originalname?.replace(/\.[^.]+$/, '') || 'Uploaded Question Paper';
    const subject = req.body.subject || 'CS301 · Mid-Sem';
    const examType = req.body.examType && EXAM_BLUEPRINTS[req.body.examType] ? req.body.examType : 'Mid-Sem';
    let analyzedQuestions = null;
    let extractor = req.body.rawText ? 'raw_text' : 'none';

    // 1. Native text extraction for TXT/MD/PDF/DOCX
    let extractedText = (req.body.rawText || '').trim();
    if (!extractedText && req.file) {
      try {
        const extracted = await extractTextFromFile(req.file);
        extractedText = extracted.text;
        extractor = extracted.extractor;
      } catch (parseErr) {
        console.warn('[paperController] Native file extraction failed:', parseErr.message);
      }
    }

    // 2. Parse extracted text into numbered questions & audit with Bloom's engine
    if (extractedText) {
      const parsed = parseQuestionsFromText(extractedText);
      if (parsed.length > 0) {
        analyzedQuestions = parsed.map((q) => analyzeQuestion(q));
      }
    }

    // 3. Gemini Vision OCR fallback for scanned PDFs / images
    if (!analyzedQuestions && req.file) {
      analyzedQuestions = await extractQuestionsWithAI(req.file, subject);
      if (analyzedQuestions) {
        extractor = 'gemini_vision';
      }
    }

    if (!analyzedQuestions || analyzedQuestions.length === 0) {
      return res.status(400).json({
        error:
          'Could not extract questions. Upload a text-based PDF, DOCX, TXT, or MD file, paste numbered text, or configure GEMINI_API_KEY for scanned PDF/image OCR.',
      });
    }

    const paper = await paperStore.createPaper({
      ownerId: req.user.uid,
      title,
      subject,
      examType,
      questions: analyzedQuestions,
      extractor,
    });

    return res.status(201).json(paper);
  } catch (err) {
    console.error('[paperController.uploadAndAuditPaper]', err);
    return res.status(500).json({ error: 'Failed to analyze question paper.' });
  }
}

async function requestEnhancement(req, res) {
  try {
    const { text, currentLevel, targetLevel, marks = 10, subject = 'General', variant = 0 } = req.body || {};
    if (!text || !String(text).trim()) {
      return res.status(400).json({ error: 'Question text is required.' });
    }

    const enhancement = await enhanceQuestion({
      text: String(text).trim(),
      currentLevel,
      targetLevel,
      marks: Number(marks) || 10,
      subject,
      variant: Number(variant) || 0,
    });

    return res.json(enhancement);
  } catch (err) {
    console.error('[paperController.requestEnhancement]', err);
    return res.status(500).json({ error: 'Failed to enhance question.' });
  }
}

async function acceptOrEditQuestion(req, res) {
  try {
    const { id, qid } = req.params;
    const { text, bloomLevel, marks, coTag, isEnhanced = true, enhancement = null } = req.body || {};

    if (text !== undefined && !String(text).trim()) {
      return res.status(400).json({ error: 'Updated question text cannot be empty.' });
    }

    const levelObj = bloomLevel ? getLevelById(bloomLevel) : null;
    const result = await paperStore.updateQuestion(
      id,
      qid,
      {
        text: text !== undefined ? String(text).trim() : undefined,
        bloomLevel: levelObj?.id,
        bloomName: levelObj?.name,
        marks: marks !== undefined ? Number(marks) : undefined,
        coTag,
        isEnhanced,
        enhancement,
      },
      req.user.uid
    );

    if (!result) {
      return res.status(404).json({ error: 'Paper or question not found.' });
    }

    return res.json(result);
  } catch (err) {
    console.error('[paperController.acceptOrEditQuestion]', err);
    return res.status(500).json({ error: 'Failed to update question.' });
  }
}

async function submitPaperToHod(req, res) {
  try {
    const paper = await paperStore.updatePaperStatus(req.params.id, 'Submitted to HOD', req.user.uid);
    if (!paper) {
      return res.status(404).json({ error: 'Question paper not found.' });
    }
    return res.json(paper);
  } catch (err) {
    console.error('[paperController.submitPaperToHod]', err);
    return res.status(500).json({ error: 'Failed to submit paper.' });
  }
}

async function exportPaperReport(req, res) {
  try {
    const paper = await paperStore.getPaperById(req.params.id, req.user.uid);
    if (!paper) {
      return res.status(404).json({ error: 'Question paper not found.' });
    }

    const includeRubric = req.query.includeRubric !== 'false';
    const includeCoPo = req.query.includeCoPo !== 'false';
    const format = req.query.format || 'json';

    const lines = [
      `# ${paper.title}`,
      `**Subject:** ${paper.subject} | **Type:** ${paper.examType} | **Alignment:** ${paper.metrics.alignmentScore}%`,
      `**Total Marks:** ${paper.metrics.totalMarks} | **Status:** ${paper.status}`,
      '',
      '## Questions',
      ...paper.questions.map(
        (q) =>
          `${q.number}. ${q.text} **(${q.marks} Marks)** [${q.bloomLevel} ${q.bloomName}${includeCoPo ? ` · ${q.coTag}` : ''}]`
      ),
    ];

    if (includeCoPo) {
      lines.push('', '## Bloom\'s Taxonomy Balance');
      for (const d of paper.metrics.distribution) {
        lines.push(`- **${d.level} ${d.name}:** ${d.actualPercent}% (Target: ${d.targetPercent}%, Count: ${d.count})`);
      }
    }

    if (includeRubric) {
      lines.push('', '## Marking Rubric Summary');
      for (const q of paper.questions) {
        const rubricItems = q.enhancement?.rubric || [
          { criterion: `Core ${q.bloomName}-level accuracy`, marks: q.marks },
        ];
        const summary = rubricItems.map((r) => `${r.criterion} (${r.marks}m)`).join('; ');
        lines.push(`- **Q${q.number}:** ${summary}`);
      }
    }

    const markdown = lines.join('\n');

    if (format === 'markdown') {
      res.setHeader('Content-Type', 'text/markdown; charset=utf-8');
      res.setHeader('Content-Disposition', `attachment; filename="${paper.id}.md"`);
      return res.send(markdown);
    }

    return res.json({
      paperId: paper.id,
      title: paper.title,
      alignmentScore: paper.metrics.alignmentScore,
      includeRubric,
      includeCoPo,
      exportedAt: new Date().toISOString(),
      markdown,
      distribution: paper.metrics.distribution,
    });
  } catch (err) {
    console.error('[paperController.exportPaperReport]', err);
    return res.status(500).json({ error: 'Failed to export paper.' });
  }
}

module.exports = {
  getTaxonomyMetadata,
  getAllPapers,
  getPaper,
  uploadAndAuditPaper,
  requestEnhancement,
  acceptOrEditQuestion,
  submitPaperToHod,
  exportPaperReport,
};
