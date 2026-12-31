import React, { useState } from 'react';
import { useAuth } from './AuthContext';
import { useNavigate } from 'react-router-dom';
import { ShieldAlert, User, Lock, ArrowRight } from 'lucide-react';

export default function Login() {
  const [email, setEmail] = useState('demo@movieboxpro.app');
  const [password, setPassword] = useState('demo123');
  const [error, setError] = useState(null);
  const [loading, setLoading] = useState(false);
  const { login } = useAuth();
  const navigate = useNavigate();

  const handleSubmit = async (e) => {
    e.preventDefault();
    setError(null);
    setLoading(true);
    try {
      await login(email, password);
      navigate('/');
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="page login-page">
      <div className="login-card">
        <div className="login-header">
          <ShieldAlert className="icon" />
          <h1>MovieBox Pro</h1>
          <p>Sign in to your account</p>
        </div>

        {error && (
          <div className="error-alert">
            <Lock size={18} /> {error}
          </div>
        )}

        <form onSubmit={handleSubmit} className="login-form">
          <div className="form-group">
            <label>Email</label>
            <input
              type="email"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              placeholder="demo@movieboxpro.app"
              required
            />
            <User size={18} className="input-icon" />
          </div>

          <div className="form-group">
            <label>Password</label>
            <input
              type="password"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              placeholder="••••••••"
              required
            />
            <Lock size={18} className="input-icon" />
          </div>

          <button type="submit" className="btn btn-primary" disabled={loading}>
            {loading ? 'Signing in...' : 'Sign In'}
            <ArrowRight size={18} className="btn-icon" />
          </button>
        </form>

        <div className="demo-credentials">
          <small>Demo credentials:</small><br/>
          demo@movieboxpro.app / demo123
        </div>

        <p className="footer-note">
          Session encryption: AES-GCM with KeyStore keys (moviebox_api_v2_aes / moviebox_api_v2_rsa)
        </p>
      </div>
    </div>
  );
}
