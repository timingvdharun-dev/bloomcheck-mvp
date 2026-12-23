require('dotenv').config();
const fs = require('node:fs');
const path = require('node:path');
const express = require('express');
const cors = require('cors');
const paperRoutes = require('./routes/paperRoutes');
const { config, useMemoryStore, isFirebaseReady } = require('./config/firebase');

const app = express();
const PORT = Number(process.env.PORT) || 8080;
const PUBLIC_DIR = path.resolve(__dirname, '../public');

app.use(
  cors({
    origin: process.env.ALLOWED_ORIGINS && process.env.ALLOWED_ORIGINS !== '*'
      ? process.env.ALLOWED_ORIGINS.split(',').map((o) => o.trim())
      : true,
  })
);
app.use(express.json({ limit: '2mb' }));

app.get('/health', (_req, res) => {
  res.json({
    status: 'ok',
    service: 'bloomcheck-backend',
    aiMode: process.env.GEMINI_API_KEY ? 'gemini' : 'rule_engine',
    storage: useMemoryStore ? 'memory' : isFirebaseReady ? 'firestore' : 'unconfigured',
    databaseId: config.databaseId,
    timestamp: new Date().toISOString(),
  });
});

app.use('/api', paperRoutes);

// Serve built Flutter Web bundle when present (same-origin HTTPS deployment)
if (fs.existsSync(path.join(PUBLIC_DIR, 'index.html'))) {
  app.use(express.static(PUBLIC_DIR));
  app.get('*', (req, res, next) => {
    if (req.path.startsWith('/api') || req.path === '/health') {
      return next();
    }
    return res.sendFile(path.join(PUBLIC_DIR, 'index.html'));
  });
}

app.use((err, _req, res, _next) => {
  if (err && err.code === 'LIMIT_FILE_SIZE') {
    return res.status(413).json({ error: 'File exceeds the 10 MB upload limit.' });
  }
  console.error('[server error]', err);
  return res.status(500).json({ error: 'Internal server error.' });
});

function start() {
  const host = process.env.K_SERVICE ? '0.0.0.0' : '127.0.0.1';
  app.listen(PORT, host, () => {
    console.log(`BloomCheck API listening on http://localhost:${PORT}`);
  });
}

if (require.main === module) {
  start();
}

module.exports = { app, start };
