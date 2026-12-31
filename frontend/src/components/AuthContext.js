import React, { createContext, useContext, useState, useEffect } from 'react';

const AuthContext = createContext(null);

const API_BASE = 'http://localhost:3000/api/v2';

export function AuthProvider({ children }) {
  const [user, setUser] = useState(null);
  const [session, setSession] = useState(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const stored = localStorage.getItem('mbp_session');
    if (stored) {
      try {
        const data = JSON.parse(stored);
        setUser(data.user);
        setSession(data.session);
      } catch (_) {}
    }
    setLoading(false);
  }, []);

  const login = async (email, password) => {
    const res = await fetch(`${API_BASE}/session/create`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ email, password })
    });
    if (!res.ok) throw new Error('Invalid credentials');
    const data = await res.json();
    const sessionData = {
      sessionKey: data.sessionKey,
      uid_v2_exp: data.uid_v2_exp,
      sk_ver: data.sk_ver
    };
    localStorage.setItem('mbp_session', JSON.stringify({ user: data.user, session: sessionData }));
    setUser(data.user);
    setSession(sessionData);
    return data;
  };

  const logout = () => {
    localStorage.removeItem('mbp_session');
    setUser(null);
    setSession(null);
  };

  const getSignedStreamUrl = async (videoId, quality = '1080p') => {
    if (!session) throw new Error('Not authenticated');
    const res = await fetch(`${API_BASE}/stream/url`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        videoId,
        quality,
        sessionKey: session.sessionKey,
        uid_v2_exp: session.uid_v2_exp
      })
    });
    if (!res.ok) throw new Error('Failed to get stream URL');
    return res.json();
  };

  const verifySession = async () => {
    if (!session) return false;
    const res = await fetch(`${API_BASE}/session/verify?sessionKey=${session.sessionKey}&uid_v2_exp=${session.uid_v2_exp}`);
    const data = await res.json();
    return data.valid;
  };

  const value = { user, session, login, logout, getSignedStreamUrl, verifySession, loading };
  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export const useAuth = () => useContext(AuthContext);
