import React, { useState, useEffect } from 'react';
import { useAuth } from './AuthContext';
import { User, ShieldAlert, Play, Crown, Clock, Layout } from 'lucide-react';

const API_BASE = 'http://localhost:3000/api/v2';

export default function Dashboard() {
  const { user, session, verifySession, logout } = useAuth();
  const [verified, setVerified] = useState(null);
  const [sessionInfo, setSessionInfo] = useState(null);

  useEffect(() => {
    const check = async () => {
      const valid = await verifySession();
      setVerified(valid);
      setSessionInfo({
        hasSession: !!session,
        sk_ver: session?.sk_ver,
        expiresAt: session?.uid_v2_exp,
        keyAliases: ['moviebox_api_v2_aes', 'moviebox_api_v2_rsa'],
        encryption: 'AES/GCM/NoPadding'
      });
    };
    check();
  }, [session, verifySession]);

  if (!user) {
    return (
      <div className="page dashboard-page">
        <div className="auth-required">
          <ShieldAlert size={48} />
          <h2>Authentication Required</h2>
          <p>Please log in to access the dashboard.</p>
        </div>
      </div>
    );
  }

  return (
    <div className="page dashboard-page">
      <div className="page-header">
        <h1>Dashboard</h1>
        <p>Welcome back, {user.email}</p>
      </div>

      <div className="dashboard-grid">
        <div className="card stat-card">
          <div className="card-icon"><User size={24} /></div>
          <div className="card-content">
            <h3>Account</h3>
            <p>{user.email}</p>
            <span className={`badge ${user.isVip ? 'vip' : 'standard'}`}>
              {user.isVip ? 'VIP Member' : 'Standard'}
            </span>
          </div>
        </div>

        <div className="card stat-card">
          <div className="card-icon"><ShieldAlert size={24} /></div>
          <div className="card-content">
            <h3>Session Status</h3>
            <p>
              {verified === true ? 'Active & Verified' : verified === false ? 'Expired' : 'Checking...'}
            </p>
            {sessionInfo?.sk_ver && <p>SK Ver: {sessionInfo.sk_ver}</p>}
          </div>
        </div>

        <div className="card stat-card">
          <div className="card-icon"><Play size={24} /></div>
          <div className="card-content">
            <h3>Playback Engines</h3>
            <p>ExoPlayer / FebPlayer</p>
            <span className="badge">HLS / DASH</span>
          </div>
        </div>

        <div className="card stat-card">
          <div className="card-icon"><Crown size={24} /></div>
          <div className="card-content">
            <h3>Stream Signing</h3>
            <p>KEY1..KEY8 CDN URLs</p>
            <span className="badge">AES-GCM</span>
          </div>
        </div>

        <div className="card info-card">
          <div className="card-icon"><Layout size={24} /></div>
          <div className="card-content">
            <h3>Architecture</h3>
            <p>
              MovieBox Pro uses a Flutter add-to-app architecture with a Java/Kotlin
              UI layer, native libapisecrets.so for key storage, and dual playback
              engines (ExoPlayer and FebPlayer/VLC).
            </p>
            <div className="tech-list">
              <div className="tech-item">
                <span className="dot"></span>
                <span>API v2 session with AES-GCM</span>
              </div>
              <div className="tech-item">
                <span className="dot"></span>
                <span>Signed CDN URLs (KEY1–KEY8)</span>
              </div>
              <div className="tech-item">
                <span className="dot"></span>
                <span>Android KeyStore key aliases</span>
              </div>
              <div className="tech-item">
                <span className="dot"></span>
                <span>FebHttpsForwarder (local cast proxy)</span>
              </div>
            </div>
          </div>
        </div>
      </div>

      <div className="dashboard-actions">
        <button onClick={logout} className="btn btn-danger">
          Logout
        </button>
      </div>
    </div>
  );
}
