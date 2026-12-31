/**
 * MovieBox Pro - Main API Routes
 * 
 * Aggregates all API v2 endpoints and mounts them under /api/v2.
 * Mirrors Retrofit interface com.movieboxpro.android.http.ApiService3.
 */

const express = require('express');
const router = express.Router();
const sessionRoutes = require('./session');
const streamRoutes = require('./stream');

// Mount session routes
router.use('/session', sessionRoutes);

// Mount stream routes
router.use('/stream', streamRoutes);

// App info endpoint (mirrors App.onCreate / version check)
router.get('/app/info', (req, res) => {
  res.json({
    app: 'MovieBox Pro',
    version: '26.1225.20',
    package: 'com.movieboxpro.android',
    minVersion: '26.0000.00',
    engines: ['auto', 'exo', 'feb'],
    defaultEngine: 'auto',
    features: {
      hls: true,
      dash: true,
      downloads: true,
      cast: true,
      subtitles: true,
      vip: true
    }
  });
});

// Video catalog endpoints
router.get('/videos', (req, res) => {
  const { type, isVip, limit, offset, search } = req.query;
  const { Video } = require('../models/Video');

  let results;
  if (search) {
    results = Video.search(search);
  } else {
    results = Video.findAll({ type, isVip: isVip !== undefined ? isVip === 'true' : null, limit: parseInt(limit) || 50, offset: parseInt(offset) || 0 });
  }

  res.json({
    videos: results.map(v => v.toJSON()),
    total: results.length,
    limit: parseInt(limit) || 50,
    offset: parseInt(offset) || 0
  });
});

router.get('/videos/:id', (req, res) => {
  const { Video } = require('../models/Video');
  const video = Video.findById(req.params.id);

  if (!video) {
    return res.status(404).json({ error: 'video not found' });
  }

  res.json({ video: video.toJSON() });
});

// Health check
router.get('/health', (req, res) => {
  res.json({ status: 'ok', timestamp: Date.now() });
});

// Subtitle endpoints (mirrors api.opensubtitles.org, srt.shegu.net)
router.get('/subtitles/search', (req, res) => {
  const { query } = req.query;
  if (!query) {
    return res.status(400).json({ error: 'query required' });
  }
  res.json({
    query,
    results: [
      { id: 'sub_001', language: 'en', format: 'srt', url: '/api/v2/subtitles/download/sub_001' },
      { id: 'sub_002', language: 'es', format: 'srt', url: '/api/v2/subtitles/download/sub_002' }
    ],
    sources: ['api.opensubtitles.org/xml-rpc', 'srt.shegu.net/api/srttovtt/index']
  });
});

router.get('/subtitles/download/:id', (req, res) => {
  res.json({ id: req.params.id, format: 'srt', content: '1\n00:00:01,000 --> 00:00:05,000\nMovie Box Pro Demo Subtitle\n' });
});

module.exports = router;
