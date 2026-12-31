/**
 * MovieBox Pro - Session Routes
 * 
 * Implements the API v2 session layer reverse-engineered from:
 *   com.movieboxpro.android.http.v2.session.* (classes4.dex)
 *   com.movieboxpro.android.http.v2.NativeApiSecrets
 * 
 * Endpoints:
 *   POST   /api/v2/session/create   - Create session (login)
 *   POST   /api/v2/session/refresh  - Refresh session
 *   GET    /api/v2/session/verify   - Verify session credentials
 *   POST   /api/v2/session/destroy  - Logout / clear session
 *   GET    /api/v2/session/keys     - Get key aliases (moviebox_api_v2_aes, moviebox_api_v2_rsa)
 */

const express = require('express');
const router = express.Router();
const { User } = require('../models/User');
const {
  generateSessionCredentials,
  verifySessionCredentials,
  secureZero,
  KEY_ALIAS_AES,
  KEY_ALIAS_RSA
} = require('../crypto/session');

/**
 * POST /api/v2/session/create
 * Body: { email, password }
 * Returns: { sessionKey, uid_v2_exp, sk_ver, user }
 */
router.post('/create', (req, res) => {
  const { email, password } = req.body;

  if (!email || !password) {
    return res.status(400).json({ error: 'email and password required' });
  }

  const user = User.findByEmail(email);
  if (!user || !user.authenticate(password)) {
    return res.status(401).json({ error: 'invalid credentials' });
  }

  const session = user.createSession();
  // Zero raw key from memory (APK zeroes key bytes after envelope creation)
  secureZero(session.rawSessionKey);

  res.json({
    sessionKey: session.sessionKey,
    uid_v2_exp: session.uid_v2_exp,
    sk_ver: session.sk_ver,
    user: user.toJSON()
  });
});

/**
 * POST /api/v2/session/refresh
 * Body: { sessionKey, uid_v2_exp, sk_ver }
 * Returns: refreshed session credentials
 */
router.post('/refresh', (req, res) => {
  const { sessionKey, uid_v2_exp, sk_ver } = req.body;

  if (!sessionKey || !uid_v2_exp) {
    return res.status(400).json({ error: 'sessionKey and uid_v2_exp required' });
  }

  const verified = verifySessionCredentials(sessionKey, uid_v2_exp);
  if (!verified) {
    return res.status(401).json({ error: 'session expired or invalid' });
  }

  // Extend expiry
  const newExpiry = Date.now() + 7 * 24 * 60 * 60 * 1000;
  // Find user by session - in production, map session to user
  const user = Array.from(require('../models/User').users.values()).find(u =>
    u.session && u.session.sessionKey === sessionKey
  );

  if (!user) {
    return res.status(401).json({ error: 'user not found for session' });
  }

  const refreshed = user.createSession(newExpiry);
  secureZero(refreshed.rawSessionKey);

  res.json({
    sessionKey: refreshed.sessionKey,
    uid_v2_exp: refreshed.uid_v2_exp,
    sk_ver: refreshed.sk_ver
  });
});

/**
 * GET /api/v2/session/verify
 * Query: sessionKey, uid_v2_exp
 * Returns: { valid: boolean, user: ... }
 */
router.get('/verify', (req, res) => {
  const { sessionKey, uid_v2_exp } = req.query;

  if (!sessionKey || !uid_v2_exp) {
    return res.status(400).json({ error: 'sessionKey and uid_v2_exp required' });
  }

  const verified = verifySessionCredentials(sessionKey, uid_v2_exp);
  const valid = !!verified;

  let user = null;
  if (valid) {
    user = Array.from(require('../models/User').users.values()).find(u =>
      u.session && u.session.sessionKey === sessionKey
    );
  }

  res.json({
    valid,
    user: user ? user.toJSON() : null,
    expiresAt: valid ? Date.now() + 7 * 24 * 60 * 60 * 1000 : null
  });
});

/**
 * POST /api/v2/session/destroy
 * Body: { sessionKey }
 * Clears the session (APK calls store.a() which clears preferences).
 */
router.post('/destroy', (req, res) => {
  const { sessionKey } = req.body;

  if (sessionKey) {
    const user = Array.from(require('../models/User').users.values()).find(u =>
      u.session && u.session.sessionKey === sessionKey
    );
    if (user) {
      user.session = null;
      require('../models/User').users.set(user.id, user);
    }
  }

  res.json({ success: true });
});

/**
 * GET /api/v2/session/keys
 * Returns key store aliases (matches APK NativeApiSecrets key aliases).
 */
router.get('/keys', (req, res) => {
  res.json({
    keyStoreAliases: [KEY_ALIAS_AES, KEY_ALIAS_RSA],
    aesAlgorithm: 'AES/GCM/NoPadding',
    keySize: 256,
    envelopeVersion: 1
  });
});

module.exports = router;
