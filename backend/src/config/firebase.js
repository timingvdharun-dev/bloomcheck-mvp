const fs = require('node:fs');
const path = require('node:path');
const { initializeApp, getApps, applicationDefault } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { getFirestore } = require('firebase-admin/firestore');

/**
 * Loads Firebase project configuration from env vars or workspace firebase-applet-config.json.
 */
function loadFirebaseConfig() {
  const configPath = path.resolve(__dirname, '../../../firebase-applet-config.json');
  let fileCfg = {};
  if (fs.existsSync(configPath)) {
    try {
      fileCfg = JSON.parse(fs.readFileSync(configPath, 'utf8'));
    } catch (err) {
      console.warn('[firebase] Could not read firebase-applet-config.json:', err.message);
    }
  }

  return {
    projectId: process.env.FIREBASE_PROJECT_ID || fileCfg.projectId || '',
    databaseId: process.env.FIRESTORE_DATABASE_ID || fileCfg.firestoreDatabaseId || 'bloomcheck-db',
  };
}

const config = loadFirebaseConfig();
const useMemoryStore = process.env.DATA_BACKEND === 'memory';

let adminApp = null;
let adminAuth = null;
let db = null;

if (!useMemoryStore && config.projectId) {
  try {
    if (getApps().length === 0) {
      adminApp = initializeApp({
        credential: applicationDefault(),
        projectId: config.projectId,
      });
    } else {
      adminApp = getApps()[0];
    }
    adminAuth = getAuth(adminApp);
    db = getFirestore(adminApp, config.databaseId);
  } catch (err) {
    console.warn('[firebase] Admin SDK initialization failed:', err.message);
  }
}

module.exports = {
  config,
  adminApp,
  adminAuth,
  db,
  useMemoryStore,
  isFirebaseReady: Boolean(adminAuth && db),
};
