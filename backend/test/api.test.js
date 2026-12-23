const test = require('node:test');
const assert = require('node:assert/strict');
const { execFileSync } = require('node:child_process');
const { app } = require('../src/server');

let server;
let baseUrl;

function buildSampleDocxBuffer() {
  // Uses python3 stdlib zipfile to build a genuine .docx archive in memory (stdout base64)
  const py = `
import zipfile, io, base64
buf = io.BytesIO()
with zipfile.ZipFile(buf, 'w') as z:
    z.writestr('[Content_Types].xml', '<?xml version="1.0" encoding="UTF-8"?><Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/></Types>')
    z.writestr('_rels/.rels', '<?xml version="1.0" encoding="UTF-8"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/></Relationships>')
    z.writestr('word/document.xml', '<?xml version="1.0" encoding="UTF-8"?><w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body><w:p><w:r><w:t>1. List four ACID properties. (2 marks)</w:t></w:r></w:p><w:p><w:r><w:t>2. Explain database normalization. (10 marks)</w:t></w:r></w:p></w:body></w:document>')
print(base64.b64encode(buf.getvalue()).decode())
`;
  const b64 = execFileSync('python3', ['-c', py], { encoding: 'utf8' }).trim();
  return Buffer.from(b64, 'base64');
}

function buildSamplePdfBuffer() {
  const stream = 'BT /F1 12 Tf 50 700 Td (1. Define polymorphism. (2 marks)) Tj 0 -20 Td (2. Compare TCP and UDP. (8 marks)) Tj ET';
  const objs = [
    '1 0 obj << /Type /Catalog /Pages 2 0 R >> endobj\n',
    '2 0 obj << /Type /Pages /Kids [3 0 R] /Count 1 >> endobj\n',
    '3 0 obj << /Type /Page /Parent 2 0 R /Resources << /Font << /F1 4 0 R >> >> /MediaBox [0 0 612 792] /Contents 5 0 R >> endobj\n',
    '4 0 obj << /Type /Font /Subtype /Type1 /BaseFont /Helvetica >> endobj\n',
    `5 0 obj << /Length ${Buffer.byteLength(stream)} >> stream\n${stream}\nendstream endobj\n`,
  ];
  let pdf = '%PDF-1.4\n';
  const offsets = [0];
  for (const obj of objs) {
    offsets.push(Buffer.byteLength(pdf));
    pdf += obj;
  }
  const xrefPos = Buffer.byteLength(pdf);
  pdf += `xref\n0 ${objs.length + 1}\n0000000000 65535 f \n`;
  for (const off of offsets.slice(1)) {
    pdf += `${String(off).padStart(10, '0')} 00000 n \n`;
  }
  pdf += `trailer << /Size ${objs.length + 1} /Root 1 0 R >>\nstartxref\n${xrefPos}\n%%EOF\n`;
  return Buffer.from(pdf, 'utf8');
}

test.before(async () => {
  await new Promise((resolve) => {
    server = app.listen(0, '127.0.0.1', () => {
      const addr = server.address();
      baseUrl = `http://127.0.0.1:${addr.port}`;
      resolve();
    });
  });
});

test.after(async () => {
  if (server) {
    await new Promise((resolve) => server.close(resolve));
  }
});

test('GET /health returns ok status', async () => {
  const res = await fetch(`${baseUrl}/health`);
  assert.equal(res.status, 200);
  const body = await res.json();
  assert.equal(body.status, 'ok');
  assert.equal(body.service, 'bloomcheck-backend');
});

test('GET /api/papers returns seeded papers scoped to signed-in user', async () => {
  const res = await fetch(`${baseUrl}/api/papers`, {
    headers: { 'x-test-user-id': 'faculty-alice' },
  });
  assert.equal(res.status, 200);
  const body = await res.json();
  assert.ok(Array.isArray(body.papers));
  assert.ok(body.papers.length >= 3);
  const alicePaper = body.papers.find((p) => p.title === 'CS301 Mid-Sem Exam');
  assert.ok(alicePaper);
  assert.equal(alicePaper.ownerId, 'faculty-alice');

  // Another user must NOT be able to read Alice's paper
  const bobRes = await fetch(`${baseUrl}/api/papers/${alicePaper.id}`, {
    headers: { 'x-test-user-id': 'faculty-bob' },
  });
  assert.equal(bobRes.status, 404);
});

test('POST /api/papers/upload extracts real DOCX file questions and marks', async () => {
  const form = new FormData();
  form.append('title', 'DBMS DOCX Upload');
  form.append('subject', 'CS301 · DBMS');
  form.append(
    'file',
    new Blob([buildSampleDocxBuffer()], {
      type: 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    }),
    'dbms_midsem.docx'
  );

  const res = await fetch(`${baseUrl}/api/papers/upload`, {
    method: 'POST',
    body: form,
  });
  assert.equal(res.status, 201);
  const paper = await res.json();
  assert.equal(paper.extractor, 'mammoth_docx');
  assert.equal(paper.questions.length, 2);
  assert.equal(paper.questions[0].marks, 2);
  assert.equal(paper.questions[1].marks, 10);
  assert.equal(paper.questions[1].needsUpgrade, true);
});

test('POST /api/papers/upload extracts real PDF file questions without page markers', async () => {
  const form = new FormData();
  form.append('title', 'OOP PDF Upload');
  form.append('subject', 'CS201 · OOP');
  form.append(
    'file',
    new Blob([buildSamplePdfBuffer()], { type: 'application/pdf' }),
    'oop_paper.pdf'
  );

  const res = await fetch(`${baseUrl}/api/papers/upload`, {
    method: 'POST',
    body: form,
  });
  assert.equal(res.status, 201);
  const paper = await res.json();
  assert.equal(paper.extractor, 'pdf_parse');
  assert.equal(paper.questions.length, 2);
  assert.equal(paper.questions[0].marks, 2);
  assert.equal(paper.questions[1].marks, 8);
  assert.equal(paper.questions[1].bloomLevel, 'L4');
  assert.ok(!paper.questions[1].text.includes('-- 1 of 1 --'));
});

test('POST /api/questions/enhance upgrades question and returns rubric', async () => {
  const res = await fetch(`${baseUrl}/api/questions/enhance`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      text: 'Explain the concept of normalization in databases.',
      currentLevel: 'L2',
      targetLevel: 'L4',
      marks: 10,
      subject: 'DBMS',
    }),
  });
  assert.equal(res.status, 200);
  const body = await res.json();
  assert.equal(body.targetLevel, 'L4');
  assert.ok(body.upgradedText.length > 10);
  assert.ok(Array.isArray(body.upgradedVerbs) && body.upgradedVerbs.length > 0);
  assert.ok(Array.isArray(body.rubric) && body.rubric.length > 0);
});

test('PATCH /api/papers/:id/questions/:qid updates alignment score and export works', async () => {
  const headers = { 'x-test-user-id': 'faculty-alice' };
  const listRes = await fetch(`${baseUrl}/api/papers`, { headers });
  const listBody = await listRes.json();
  const cs301Summary = listBody.papers.find((p) => p.title === 'CS301 Mid-Sem Exam');
  assert.ok(cs301Summary);

  const beforeRes = await fetch(`${baseUrl}/api/papers/${cs301Summary.id}`, { headers });
  const beforePaper = await beforeRes.json();

  const patchRes = await fetch(`${baseUrl}/api/papers/${cs301Summary.id}/questions/q-2`, {
    method: 'PATCH',
    headers: { 'Content-Type': 'application/json', ...headers },
    body: JSON.stringify({
      text: 'Analyze an unnormalized table, differentiate between 2NF and 3NF, and justify your decomposition.',
      bloomLevel: 'L4',
      isEnhanced: true,
    }),
  });
  assert.equal(patchRes.status, 200);
  const patchBody = await patchRes.json();
  assert.equal(patchBody.question.bloomLevel, 'L4');
  assert.equal(patchBody.question.isEnhanced, true);
  assert.ok(patchBody.paper.metrics.alignmentScore >= beforePaper.metrics.alignmentScore);

  const exportRes = await fetch(`${baseUrl}/api/papers/${cs301Summary.id}/export?format=markdown`, { headers });
  assert.equal(exportRes.status, 200);
  const md = await exportRes.text();
  assert.ok(md.includes('CS301 Mid-Sem Exam'));
  assert.ok(md.includes('Bloom\'s Taxonomy Balance'));
});
