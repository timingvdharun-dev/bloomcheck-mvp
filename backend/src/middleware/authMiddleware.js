const { adminAuth, useMemoryStore } = require('../config/firebase');

/**
 * Verifies Firebase ID token from the Authorization: Bearer <token> header.
 * Never decodes tokens without signature verification.
 *
 * When DATA_BACKEND=memory (isolated local unit tests only), attaches a test user
 * if a matching test header is supplied.
 */
async function requireAuth(req, res, next) {
  const authHeader = req.headers.authorization || '';
  const match = authHeader.match(/^Bearer\s+(.+)$/i);

  if (useMemoryStore && process.env.NODE_ENV !== 'production') {
    const testUid = req.headers['x-test-user-id'];
    if (testUid && typeof testUid === 'string') {
      req.user = {
        uid: testUid,
        email: req.headers['x-test-user-email'] || 'faculty@bloomcheck.edu',
        name: 'Test Faculty',
      };
      return next();
    }
    // In memory test mode without explicit header, allow default test faculty ID
    req.user = {
      uid: 'test-faculty-uid',
      email: 'faculty@bloomcheck.edu',
      name: 'Test Faculty',
    };
    return next();
  }

  if (!match) {
    return res.status(401).json({
      error: 'Authentication required. Please sign in with Google.',
    });
  }

  if (!adminAuth) {
    return res.status(503).json({
      error: 'Authentication service is not configured on this server.',
    });
  }

  try {
    const decoded = await adminAuth.verifyIdToken(match[1]);
    req.user = {
      uid: decoded.uid,
      email: decoded.email || '',
      name: decoded.name || '',
    };
    return next();
  } catch (err) {
    console.warn('[authMiddleware] Token verification failed:', err.code || err.message);
    return res.status(401).json({
      error: 'Invalid or expired sign-in token. Please sign in again.',
    });
  }
}

module.exports = { requireAuth };
