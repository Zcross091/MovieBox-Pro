/**
 * MovieBox Pro - Stream Routes
 * 
 * Implements stream URL signing and playback endpoints reverse-engineered from:
 *   com.movieboxpro.android.http.ApiService3 (download, downloadCall)
 *   com.movieboxpro.android.service.DownloadService (getDownloadUrl)
 *   com.movieboxpro.android.utils.m3u8.* (HLS download/merge)
 *   com.movieboxpro.android.player.feb.x0 (FebHttpsForwarder local proxy)
 * 
 * Endpoints:
 *   POST   /api/v2/stream/url        - Get signed CDN URL for a video
 *   GET    /api/v2/stream/qualities  - Available quality tiers
 *   GET    /api/v2/stream/hls/:id    - HLS manifest (placeholder)
 *   GET    /api/v2/stream/proxy      - Local forwarder for cast (127.0.0.1)
 */

const express = require('express');
const router = express.Router();
const { Video } = require('../models/Video');
const { signStreamUrl, validateSignedUrl } = require('../crypto/session');

/**
 * POST /api/v2/stream/url
 * Body: { videoId, quality, season, episode, region, sessionKey, uid_v2_exp }
 * Returns: { streamUrl, quality, expiry, keyParams }
 * 
 * Mirrors: MovieBean.getDownloadUrl() / TvBean.getDownloadUrl()
 */
router.post('/url', (req, res) => {
  const { videoId, quality = '1080p', season, episode, region = 'world', sessionKey, uid_v2_exp } = req.body;

  if (!videoId) {
    return res.status(400).json({ error: 'videoId required' });
  }

  // Optional session verification (APK requires valid session for VIP content)
  if (sessionKey && uid_v2_exp) {
    const { verifySessionCredentials } = require('../crypto/session');
    const verified = verifySessionCredentials(sessionKey, uid_v2_exp);
    if (!verified) {
      return res.status(401).json({ error: 'session expired or invalid' });
    }
  }

  const video = Video.findById(videoId);
  if (!video) {
    return res.status(404).json({ error: 'video not found' });
  }

  if (video.isVip && !(sessionKey && uid_v2_exp)) {
    return res.status(403).json({ error: 'VIP content requires valid session' });
  }

  const streamUrl = video.getDownloadUrl({
    season,
    episode,
    quality,
    region
  });

  const validation = validateSignedUrl(streamUrl);
  const expiry = validation.valid ? validation.expiry : null;

  res.json({
    streamUrl,
    videoId,
    quality,
    expiry,
    region,
    keyParams: {
      KEY1: 'auth_token',
      KEY2: String(expiry),
      KEY3: quality === 'org' ? '15' : '10',
      KEY4: region,
      KEY5: `output_${videoId}.mp4`,
      KEY7: 'febbox_video_quality_list_v3',
      KEY8: String(Math.floor((expiry || 0) / 60))
    },
    player: 'exo_or_feb', // APK supports Setting_exo_Engine / Setting_feb_Engine
    userAgent: 'FebPlayer'
  });
});

/**
 * GET /api/v2/stream/qualities
 * Returns available quality tiers.
 */
router.get('/qualities', (req, res) => {
  res.json({
    qualities: ['360p', '720p', '1080p', '4K', '8K', 'org'],
    default: '1080p',
    qualityListId: 'febbox_video_quality_list_v3',
    descriptions: {
      '360p': 'SD',
      '720p': 'HD',
      '1080p': 'Full HD',
      '4K': 'Ultra HD',
      '8K': 'Ultra HD 8K',
      org: 'Original / Source'
    }
  });
});

/**
 * GET /api/v2/stream/hls/:videoId
 * Returns an HLS master manifest (placeholder - in production serve .m3u8 files).
 * Mirrors: master.m3u8, index.m3u8 references in APK.
 */
router.get('/hls/:videoId', (req, res) => {
  const { videoId } = req.params;
  const video = Video.findById(videoId);

  if (!video) {
    return res.status(404).json({ error: 'video not found' });
}

const baseUrl = `${req.protocol}://${req.get('host')}`;
const manifest = `#EXTM3U
#EXT-X-VERSION:3
#EXT-X-STREAM-INF:BANDWIDTH=1500000,RESOLUTION=640x360,CODECS="avc1.42001e,mp4a.40.2"
${baseUrl}/api/v2/stream/segment/${videoId}/360p.m3u8
#EXT-X-STREAM-INF:BANDWIDTH=3000000,RESOLUTION=1280x720,CODECS="avc1.42001f,mp4a.40.2"
${baseUrl}/api/v2/stream/segment/${videoId}/720p.m3u8
#EXT-X-STREAM-INF:BANDWIDTH=5000000,RESOLUTION=1920x1080,CODECS="avc1.420028,mp4a.40.2"
${baseUrl}/api/v2/stream/segment/${videoId}/1080p.m3u8
`;

res.set('Content-Type', 'application/vnd.apple.mpegurl');
res.send(manifest);
});

/**
 * Local forwarder health check (mirrors FebHttpsForwarder on 127.0.0.1:<port>).
 * In the APK, this runs locally on the device. Here we expose it as an endpoint.
 */
router.get('/proxy/health', (req, res) => {
  res.json({
    service: 'FebHttpsForwarder',
    status: 'running',
    localAddress: '127.0.0.1',
    note: 'In the Android APK, this runs as a local ServerSocket on the device.'
  });
});

module.exports = router;
