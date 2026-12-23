const { analyzeQuestion, enhanceQuestionRuleBased } = require('./bloomAnalyzer');
const { getLevelById } = require('../config/bloomTaxonomy');

/**
 * Calls the Gemini API when GEMINI_API_KEY is configured.
 * Gracefully falls back to the deterministic Bloom's rule engine otherwise.
 */
async function callGeminiJson(prompt, inlineFile = null) {
  const apiKey = process.env.GEMINI_API_KEY;
  if (!apiKey) return null;

  const model = process.env.GEMINI_MODEL || 'gemini-2.5-flash';
  const url = `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${encodeURIComponent(apiKey)}`;

  const parts = [{ text: prompt }];
  if (inlineFile && inlineFile.buffer && inlineFile.mimeType) {
    parts.push({
      inline_data: {
        mime_type: inlineFile.mimeType,
        data: inlineFile.buffer.toString('base64'),
      },
    });
  }

  const response = await fetch(url, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      contents: [{ parts }],
      generationConfig: {
        responseMimeType: 'application/json',
        temperature: 0.4,
      },
    }),
  });

  if (!response.ok) {
    const errText = await response.text();
    throw new Error(`Gemini API error (${response.status}): ${errText.slice(0, 200)}`);
  }

  const data = await response.json();
  const raw = data?.candidates?.[0]?.content?.parts?.[0]?.text;
  if (!raw) return null;
  return JSON.parse(raw);
}

/**
 * Extracts and audits questions from an uploaded file (image/PDF) using Gemini Vision
 * when available, or returns null so the caller can use the text parser + rule engine.
 */
async function extractQuestionsWithAI(file, subject = 'General') {
  if (!process.env.GEMINI_API_KEY || !file) return null;

  const isSupportedInline =
    file.mimetype?.startsWith('image/') || file.mimetype === 'application/pdf';
  if (!isSupportedInline) return null;

  const prompt = `You are an academic exam-paper auditor specializing in Bloom's Revised Taxonomy (L1 Remember, L2 Understand, L3 Apply, L4 Analyze, L5 Evaluate, L6 Create).
Extract every question from this ${subject} exam paper and return STRICT JSON matching:
{
  "questions": [
    {
      "number": 1,
      "text": "full question text",
      "marks": 5,
      "bloomLevel": "L1|L2|L3|L4|L5|L6",
      "detectedVerbs": ["verb"],
      "coTag": "CO1"
    }
  ]
}`;

  try {
    const parsed = await callGeminiJson(prompt, {
      buffer: file.buffer,
      mimeType: file.mimetype,
    });
    if (!Array.isArray(parsed?.questions) || parsed.questions.length === 0) {
      return null;
    }
    return parsed.questions.map((q, idx) => {
      const analyzed = analyzeQuestion({
        id: `q-${idx + 1}`,
        number: q.number || idx + 1,
        text: q.text,
        marks: q.marks || 5,
        coTag: q.coTag,
      });
      if (q.bloomLevel && /^L[1-6]$/.test(q.bloomLevel)) {
        const lvl = getLevelById(q.bloomLevel);
        analyzed.bloomLevel = lvl.id;
        analyzed.bloomName = lvl.name;
      }
      if (Array.isArray(q.detectedVerbs) && q.detectedVerbs.length > 0) {
        analyzed.detectedVerbs = q.detectedVerbs;
      }
      return analyzed;
    });
  } catch (err) {
    console.warn('[aiService] Gemini extraction fallback:', err.message);
    return null;
  }
}

/**
 * Enhances a single exam question toward a target Bloom's Taxonomy level.
 */
async function enhanceQuestion({ text, currentLevel, targetLevel, marks = 10, subject = 'General', variant = 0 }) {
  const target = getLevelById(targetLevel || 'L4');
  const current = getLevelById(currentLevel || 'L2');

  if (process.env.GEMINI_API_KEY) {
    const prompt = `Upgrade this ${subject} exam question (${marks} marks) from Bloom's level ${current.id} (${current.name}) to ${target.id} (${target.name}).
Keep any technical terms, formulas, or core topic intact. Ensure the rewritten question is crisp, fair, and measurable.
Return STRICT JSON:
{
  "upgradedText": "rewritten question",
  "weakVerbs": ["weak or low-level verb from original"],
  "upgradedVerbs": ["measurable verbs used in upgraded version"],
  "rationale": "one short sentence explaining why this matches ${marks} marks and ${target.id}",
  "coTag": "CO1..CO5",
  "rubric": [
    { "criterion": "short rubric point", "marks": 3 }
  ]
}
Original question: "${text}"
Variation hint: #${variant + 1}`;

    try {
      const result = await callGeminiJson(prompt);
      if (result?.upgradedText) {
        return {
          originalText: text,
          upgradedText: result.upgradedText,
          fromLevel: current.id,
          targetLevel: target.id,
          targetLevelName: target.name,
          weakVerbs: Array.isArray(result.weakVerbs) ? result.weakVerbs : [],
          upgradedVerbs: Array.isArray(result.upgradedVerbs) ? result.upgradedVerbs : [],
          rationale: result.rationale || `Aligned to ${target.id} (${target.name}) for ${marks} marks.`,
          coTag: result.coTag || 'CO2',
          rubric: Array.isArray(result.rubric) ? result.rubric : [],
          source: 'gemini_ai',
        };
      }
    } catch (err) {
      console.warn('[aiService] Gemini enhancement fallback:', err.message);
    }
  }

  return enhanceQuestionRuleBased({
    text,
    currentLevel: current.id,
    targetLevel: target.id,
    marks,
    variant,
  });
}

module.exports = {
  extractQuestionsWithAI,
  enhanceQuestion,
};
