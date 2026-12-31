/**
 * MovieBox Pro - User Model
 * 
 * Mirrors com.movieboxpro.android.model.user.UserModel.UserData
 * with session_key, uid_v2_exp, sk_ver fields found in DEX.
 */

const crypto = require('crypto');
const { generateSessionCredentials, secureZero } = require('../crypto/session');

// In-memory user store (replace with database in production)
const users = new Map();

class User {
  constructor({ email, password, uid, isVip = false, vipExpire = null }) {
    this.id = uid || crypto.randomUUID();
    this.email = email;
    this.passwordHash = password ? crypto.createHash('sha256').update(password).digest('hex') : null;
    this.isVip = isVip;
    this.vipExpire = vipExpire;
    this.createdAt = Date.now();
    this.session = null; // { sessionKey, uid_v2_exp, sk_ver, rawSessionKey }
  }

  static create({ email, password, uid, isVip = false, vipExpire = null }) {
    const user = new User({ email, password, uid, isVip, vipExpire });
    users.set(user.id, user);
    return user;
  }

  static findById(id) {
    return users.get(id);
  }

  static findByEmail(email) {
    for (const user of users.values()) {
      if (user.email === email) return user;
    }
    return null;
  }

  authenticate(password) {
    if (!this.passwordHash) return false;
    return this.passwordHash === crypto.createHash('sha256').update(password).digest('hex');
  }

  createSession(expiryMs = Date.now() + 7 * 24 * 60 * 60 * 1000) { // 7 days default
    const creds = generateSessionCredentials(this.id, expiryMs);
    // Zero the raw key from memory after storing envelope
    secureZero(creds.rawSessionKey);
    this.session = {
      sessionKey: creds.sessionKey,
      uid_v2_exp: creds.uid_v2_exp,
      sk_ver: creds.sk_ver,
      createdAt: Date.now(),
      expiresAt: expiryMs
    };
    users.set(this.id, this);
    return this.session;
  }

  getSessionData() {
    return this.session;
  }

  toJSON() {
    return {
      id: this.id,
      email: this.email,
      isVip: this.isVip,
      vipExpire: this.vipExpire,
      createdAt: this.createdAt,
      hasSession: !!this.session
    };
  }
}

// Seed a demo user
User.create({
  email: 'demo@movieboxpro.app',
  password: 'demo123',
  uid: 'demo_user_001',
  isVip: true,
  vipExpire: Date.now() + 365 * 24 * 60 * 60 * 1000
});

module.exports = { User, users };
