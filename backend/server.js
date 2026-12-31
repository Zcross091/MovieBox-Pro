/**
 * MovieBox Pro - Backend Server
 * 
 * Express.js API server implementing the architecture reverse-engineered
 * from the MovieBox Pro APK (26.1225.20).
 * 
 * Architecture (from streams.txt):
 *   - API v2 session with AES-GCM encryption (libapisecrets.so via JNI)
 *   - SharedPreferences session storage (session_key, uid_v2_exp, sk_ver)
 *   - Android KeyStore: moviebox_api_v2_aes, moviebox_api_v2_rsa
 *   - Signed CDN URLs with KEY1..KEY8 parameters
 *   - Dual playback: ExoPlayer / FebPlayer (VLC + FFmpeg + live555)
 *   - Local forwarder: FebHttpsForwarder on 127.0.0.1:<port>
 *   - HLS/DASH streaming support
 *   - Downloads via Room DB + FFmpegKit
 *   - Cast via NanoHTTPD / DLNA / AirPlay
 */

const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const rateLimit = require('express-rate-limit');
const apiRoutes = require('./routes/api');

const PORT = process.env.PORT || 3000;
const HOST = process.env.HOST || '0.0.0.0';

const app = express();

// Security headers
app.use(helmet());

// CORS
app.use(cors({
  origin: process.env.CORS_ORIGIN || '*',
  methods: ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS'],
  allowedHeaders: ['Content-Type', 'Authorization', 'X-Session-Key']
}));

// Rate limiting
app.use(rateLimit({
  windowMs: 15 * 60 * 1000, // 15 minutes
  max: 100, // limit each IP to 100 requests per windowMs
  message: { error: 'Too many requests, please try again later.' }
}));

// Body parsing
app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ extended: true }));

// Request logging
app.use((req, res, next) => {
  console.log(`[${new Date().toISOString()}] ${req.method} ${req.originalUrl}`);
  next();
});

// API routes
app.use('/api/v2', apiRoutes);

// Root endpoint
app.get('/', (req, res) => {
  res.json({
    service: 'MovieBox Pro API',
    version: '26.1225.20',
    status: 'running',
    endpoints: {
      app: '/api/v2/app/info',
      health: '/api/v2/health',
      session: {
        create: 'POST /api/v2/session/create',
        refresh: 'POST /api/v2/session/refresh',
        verify: 'GET /api/v2/session/verify',
        destroy: 'POST /api/v2/session/destroy',
        keys: 'GET /api/v2/session/keys'
      },
      stream: {
        url: 'POST /api/v2/stream/url',
        qualities: 'GET /api/v2/stream/qualities',
        hls: 'GET /api/v2/stream/hls/:videoId',
        proxy: 'GET /api/v2/stream/proxy/health'
      },
      videos: {
        list: 'GET /api/v2/videos',
        detail: 'GET /api/v2/videos/:id'
      },
      subtitles: {
        search: 'GET /api/v2/subtitles/search',
        download: 'GET /api/v2/subtitles/download/:id'
      }
    }
  });
});

// 404 handler
app.use((req, res) => {
  res.status(404).json({ error: 'Endpoint not found' });
});

// Error handler
app.use((err, req, res, next) => {
  console.error(err.stack);
  res.status(500).json({ error: 'Internal server error', message: err.message });
});

const server = app.listen(PORT, HOST, () => {
  console.log(`
╔═══════════════════════════════════════════════════════════════╗
║           MOVIEBOX PRO BACKEND SERVER                        ║
║                                                              ║
║  Version: 26.1225.20                                         ║
║  Package: com.movieboxpro.android                            ║
║  Server: http://${HOST}:${PORT}                              ║
║                                                              ║
║  Architecture:                                               ║
║  • API v2 session with AES-GCM encryption                    ║
║  • Signed CDN URLs (KEY1..KEY8)                              ║
║  • Dual playback: ExoPlayer / FebPlayer                      ║
║  • HLS / DASH streaming                                      ║
║  • Local forwarder (FebHttpsForwarder)                       ║
╚═══════════════════════════════════════════════════════════════╝
  `);
});

process.on('uncaughtException', (err) => {
  console.error('Uncaught Exception:', err);
  process.exit(1);
});

process.on('unhandledRejection', (reason, promise) => {
  console.error('Unhandled Rejection at:', promise, 'reason:', reason);
});

module.exports = { app, server };
