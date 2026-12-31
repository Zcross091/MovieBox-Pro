/**
 * MovieBox Pro - Session Crypto Module
 * 
 * Implements the AES-GCM session encryption/decryption layer reverse-engineered
 * from com.movieboxpro.android.http.v2.session.c (classes4.dex).
 * 
 * Envelope format (matching the APK):
 *   byte[0]   = version (0x01)
 *   byte[1]   = IV length
 *   byte[2..] = IV + ciphertext
 * 
 * Uses AES/GCM/NoPadding with keys stored in server-side key store.
 */

const crypto = require('crypto');

const ENVELOPE_VERSION = 1;
const IV_LENGTH = 12;
const TAG_LENGTH = 16; // GCM tag is 16 bytes
const KEY_ALIAS_AES = 'moviebox_api_v2_aes';
const KEY_ALIAS_RSA = 'moviebox_api_v2_rsa';

// In-memory key store (in production, use HSM or AWS KMS / Azure Key Vault)
const keyStore = new Map();

/**
 * Generate or retrieve a key from the store.
 * Mirrors Android KeyStore behavior: keys are generated once and persist.
 */
function getKey(alias) {
  if (!keyStore.has(alias)) {
    const key = crypto.randomBytes(32); // 256-bit AES key
    keyStore.set(alias, key);
  }
  return keyStore.get(alias);
}

/**
 * Encrypt a session envelope (matches class c.d() - encrypt).
 * 
 * @param {Buffer} plaintext - The session key bytes to encrypt
 * @returns {Buffer} - Envelope: [version][ivLen][iv][ciphertext+tag]
 */
function encryptSessionEnvelope(plaintext) {
  const key = getKey(KEY_ALIAS_AES);
  const iv = crypto.randomBytes(IV_LENGTH);
  const cipher = crypto.createCipheriv('aes-256-gcm', key, iv);
  cipher.setAAD(Buffer.from([ENVELOPE_VERSION]));

  const encrypted = cipher.update(plaintext);
  const combined = Buffer.concat([encrypted, cipher.final()]);
  const tag = cipher.getAuthTag();

  const envelope = Buffer.alloc(2 + IV_LENGTH + combined.length + TAG_LENGTH);
  envelope[0] = ENVELOPE_VERSION;
  envelope[1] = IV_LENGTH;
  iv.copy(envelope, 2);
  combined.copy(envelope, 2 + IV_LENGTH);
  tag.copy(envelope, 2 + IV_LENGTH + combined.length);

  return envelope;
}

/**
 * Decrypt a session envelope (matches class c.c() - decrypt).
 * 
 * @param {Buffer} envelope - [version][ivLen][iv][ciphertext+tag]
 * @returns {Buffer} - Decrypted plaintext
 * @throws {Error} If envelope version is unsupported or decryption fails
 */
function decryptSessionEnvelope(envelope) {
  if (envelope.length < 3) {
    throw new Error('Invalid AES-GCM session envelope');
  }

  const version = envelope[0];
  if (version !== ENVELOPE_VERSION) {
    throw new Error('Unsupported session envelope version');
  }

  const ivLen = envelope[1] & 0xff;
  if (ivLen <= 0 || envelope.length <= ivLen + 2) {
    throw new Error('Invalid AES-GCM session envelope');
  }

  const ivStart = 2;
  const ivEnd = ivStart + ivLen;
  const ctStart = ivEnd;
  // Last TAG_LENGTH bytes are the GCM authentication tag
  const ctEnd = envelope.length - TAG_LENGTH;
  const ctLen = ctEnd - ctStart;

  if (ctLen <= 0) {
    throw new Error('Invalid AES-GCM session envelope: no ciphertext');
  }

  const iv = envelope.subarray(ivStart, ivEnd);
  const ciphertext = envelope.subarray(ctStart, ctEnd);
  const tag = envelope.subarray(ctEnd);

  const key = getKey(KEY_ALIAS_AES);
  const decipher = crypto.createDecipheriv('aes-256-gcm', key, iv);
  decipher.setAuthTag(tag);
  decipher.setAAD(Buffer.from([ENVELOPE_VERSION]));

  const decrypted = Buffer.concat([
    decipher.update(ciphertext),
    decipher.final()
  ]);

  return decrypted;
}

/**
 * Generate a signed session key pair for a user.
 * Mirrors the session.j / SessionCredentials structure.
 */
function generateSessionCredentials(userId, expiryMs) {
  const sessionKey = crypto.randomBytes(32);
  const skVer = crypto.randomBytes(16).toString('hex');

  const envelope = encryptSessionEnvelope(sessionKey);
  const envelopeB64 = envelope.toString('base64').replace(/\n/g, '');

  return {
    sessionKey: envelopeB64,   // Stored in SharedPreferences as "session_key"
    uid_v2_exp: String(Math.floor(expiryMs / 1000)), // Stored as "uid_v2_exp"
    sk_ver: skVer,             // Stored as "sk_ver"
    rawSessionKey: sessionKey  // Only available in memory, zeroed after use
  };
}

/**
 * Verify and extract session credentials from stored envelope.
 * Mirrors session.e.e() - load session from preferences.
 */
function verifySessionCredentials(storedSessionKeyB64, expiryStr) {
  if (!storedSessionKeyB64) return null;

  try {
    const envelope = Buffer.from(storedSessionKeyB64, 'base64');
    const sessionKey = decryptSessionEnvelope(envelope);
    const expiry = parseInt(expiryStr, 10);

    if (isNaN(expiry) || Date.now() > expiry * 1000) {
      return null; // Session expired
    }

    return { sessionKey, expiry, valid: true };
  } catch (err) {
    return null;
  }
}

/**
 * Securely zero a Buffer (mirrors ArraysKt.fill$default used in APK).
 */
function secureZero(buffer) {
  if (Buffer.isBuffer(buffer)) {
    buffer.fill(0);
  }
}

/**
 * Sign a CDN stream URL with KEY1..KEY8 parameters (matches APK format).
 * 
 * @param {Object} params
 * @param {string} params.videoId - Video identifier
 * @param {string} params.quality - Quality tier (360p, 720p, 1080p, 4K, 8K, org)
 * @param {number} params.expiry - Unix timestamp for URL expiry
 * @param {string} params.region - Region code (e.g., "world")
 * @returns {string} - Signed CDN URL
 */
function signStreamUrl({ videoId, quality = '1080p', expiry, region = 'world' }) {
  const expiryTs = expiry || Math.floor(Date.now() / 1000) + 3600; // Default 1 hour
  const key1 = crypto.createHash('sha256')
    .update(`${videoId}:${expiryTs}:${quality}`)
    .digest('base64url')
    .replace(/=+$/, '');

  const key7 = 'febbox_video_quality_list_v3';
  const key8 = Math.floor(expiryTs / 60); // Segment count approximation

  const outputFile = `output_${videoId}.mp4`;
  const pathSegments = videoId.split('/');
  const filename = pathSegments[pathSegments.length - 1] || videoId;

  const baseUrl = `https://sz-hk1.shegu.net:8443/vip/p4/2026/4/10/8/${filename}`;
  const params = new URLSearchParams({
    KEY1: key1,
    KEY2: String(expiryTs),
    KEY3: quality === 'org' ? '15' : '10',
    KEY4: region,
    KEY5: outputFile,
    KEY7: key7,
    KEY8: String(key8)
  });

  return `${baseUrl}?${params.toString()}`;
}

/**
 * Validate a signed CDN URL's KEY parameters.
 */
function validateSignedUrl(url) {
  try {
    const parsed = new URL(url);
    const key1 = parsed.searchParams.get('KEY1');
    const key2 = parsed.searchParams.get('KEY2');
    const key7 = parsed.searchParams.get('KEY7');

    if (!key1 || !key2 || !key7) {
      return { valid: false, reason: 'Missing required KEY parameters' };
    }

    const expiry = parseInt(key2, 10);
    if (isNaN(expiry) || Date.now() > expiry * 1000) {
      return { valid: false, reason: 'URL expired' };
    }

    return { valid: true, expiry, key1, key7 };
  } catch (err) {
    return { valid: false, reason: 'Invalid URL format' };
  }
}

module.exports = {
  ENVELOPE_VERSION,
  getKey,
  encryptSessionEnvelope,
  decryptSessionEnvelope,
  generateSessionCredentials,
  verifySessionCredentials,
  secureZero,
  signStreamUrl,
  validateSignedUrl,
  KEY_ALIAS_AES,
  KEY_ALIAS_RSA
};
