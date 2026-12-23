const { PDFParse } = require('pdf-parse');
const mammoth = require('mammoth');

/**
 * Splits raw exam paper text into numbered questions and extracts mark allocations.
 * Supports formats like:
 *   "1. Explain normalization in databases. (10 marks)"
 *   "Q2) List ACID properties. [5]"
 *   "3. Compare TCP and UDP. - 8M"
 */
function parseQuestionsFromText(rawText) {
  const normalized = String(rawText || '')
    .replace(/\r\n/g, '\n')
    .replace(/\t/g, ' ')
    .trim();

  if (!normalized) return [];

  // Split on lines starting with Q1., Q1), 1., 1), etc.
  const lines = normalized.split('\n').map((l) => l.trim()).filter(Boolean);
  const blocks = [];
  let current = null;

  const questionHeader = /^(?:Q\.?\s*)?(\d+)\s*[.):\-]\s*(.+)$/i;

  for (const line of lines) {
    const match = line.match(questionHeader);
    if (match) {
      if (current) blocks.push(current);
      current = { number: Number(match[1]), text: match[2].trim() };
    } else if (current) {
      current.text += ` ${line}`;
    } else {
      blocks.push({ number: blocks.length + 1, text: line });
    }
  }
  if (current) blocks.push(current);

  return blocks
    .map((block, idx) => {
      let text = block.text.trim();
      let marks = 5;

      const markPatterns = [
        /[\[(]\s*(\d{1,2})\s*(?:marks?|m|pts?)\s*[\])]\s*$/i,
        /[\[(]\s*(\d{1,2})\s*[\])]\s*$/i,
        /[-–—]\s*(\d{1,2})\s*(?:marks?|m)\s*$/i,
      ];
      for (const pattern of markPatterns) {
        const m = text.match(pattern);
        if (m) {
          marks = Math.max(1, Number(m[1]));
          text = text.replace(pattern, '').trim();
          break;
        }
      }

      return {
        id: `q-${idx + 1}`,
        number: block.number || idx + 1,
        text,
        marks,
      };
    })
    .filter((q) => q.text.length >= 4);
}

/**
 * Extracts raw text from uploaded PDF, DOCX, TXT, MD, or CSV files.
 * Returns { text, extractor } or throws a descriptive error on corrupt files.
 */
async function extractTextFromFile(file) {
  if (!file || !file.buffer) {
    return { text: '', extractor: 'none' };
  }

  const mime = (file.mimetype || '').toLowerCase();
  const name = (file.originalname || '').toLowerCase();

  // Plain text formats
  if (
    mime.startsWith('text/') ||
    name.endsWith('.txt') ||
    name.endsWith('.md') ||
    name.endsWith('.csv')
  ) {
    return {
      text: file.buffer.toString('utf8'),
      extractor: 'plain_text',
    };
  }

  // PDF extraction via pdf-parse v2
  if (mime === 'application/pdf' || name.endsWith('.pdf')) {
    const parser = new PDFParse({ data: new Uint8Array(file.buffer) });
    try {
      const result = await parser.getText({ pageJoiner: '' });
      const cleaned = (result?.text || '')
        .replace(/\s*--\s*\d+\s+of\s+\d+\s*--\s*/g, '\n')
        .trim();
      return {
        text: cleaned,
        extractor: 'pdf_parse',
      };
    } finally {
      await parser.destroy().catch(() => {});
    }
  }

  // DOCX extraction via mammoth
  if (
    mime === 'application/vnd.openxmlformats-officedocument.wordprocessingml.document' ||
    name.endsWith('.docx')
  ) {
    const result = await mammoth.extractRawText({ buffer: file.buffer });
    return {
      text: (result?.value || '').trim(),
      extractor: 'mammoth_docx',
    };
  }

  return { text: '', extractor: 'unsupported' };
}

module.exports = {
  parseQuestionsFromText,
  extractTextFromFile,
};
