import React, { useState, useEffect } from 'react';
import { useParams, useNavigate } from 'react-router-dom';
import { useAuth } from './AuthContext';
import { ArrowLeft, Play, Pause, Volume2, VolumeX, Maximize, Minimize, Hd, Crown } from 'lucide-react';

const API_BASE = 'http://localhost:3000/api/v2';

export default function VideoPlayer() {
  const { id } = useParams();
  const navigate = useNavigate();
  const { user, session, getSignedStreamUrl } = useAuth();

  const [video, setVideo] = useState(null);
  const [streamUrl, setStreamUrl] = useState(null);
  const [streamError, setStreamError] = useState(null);
  const [loading, setLoading] = useState(true);
  const [isPlaying, setIsPlaying] = useState(false);
  const [quality, setQuality] = useState('1080p');
  const [volume, setVolume] = useState(1);
  const [isMuted, setIsMuted] = useState(false);
  const [isFullscreen, setIsFullscreen] = useState(false);

  const qualities = ['360p', '720p', '1080p', '4K', '8K', 'org'];

  useEffect(() => {
    fetch(`${API_BASE}/videos/${id}`)
      .then((r) => r.json())
      .then((data) => {
        setVideo(data.video);
        setLoading(false);
      })
      .catch((err) => {
        setStreamError('Failed to load video details');
        setLoading(false);
      });
  }, [id]);

  const fetchStream = async (q) => {
    if (!session) {
      setStreamError('Authentication required for streaming');
      return;
    }
    try {
      setLoading(true);
      const data = await getSignedStreamUrl(id, q);
      setStreamUrl(data.streamUrl);
      setLoading(false);
    } catch (err) {
      setStreamError(err.message || 'Failed to get stream URL');
      setLoading(false);
    }
  };

  useEffect(() => {
    if (video && session) {
      fetchStream(quality);
    }
  }, [video, session, quality]);

  const togglePlay = () => setIsPlaying(!isPlaying);
  const toggleMute = () => setIsMuted(!isMuted);
  const toggleFullscreen = () => setIsFullscreen(!isFullscreen);

  if (loading && !video) {
    return (
      <div className="page player-page loading">
        <div className="loader">Loading video...</div>
      </div>
    );
  }

  if (streamError) {
    return (
      <div className="page player-page error">
        <div className="error-card">
          <h2>Stream Error</h2>
          <p>{streamError}</p>
          <button onClick={() => navigate('/')} className="btn btn-primary">Back to Home</button>
        </div>
      </div>
    );
  }

  return (
    <div className={`page player-page ${isFullscreen ? 'fullscreen' : ''}`}>
      <div className="player-header">
        <button onClick={() => navigate('/')} className="btn back-btn">
          <ArrowLeft size={20} /> Back
        </button>
        <h1>{video?.title}</h1>
        {video?.isVip && (
          <span className="vip-badge"><Crown size={16} /> VIP Content</span>
        )}
      </div>

      <div className="player-container">
        <div className="video-wrapper">
          <video
            ref={(el) => (window.videoEl = el)}
            src={streamUrl}
            autoPlay
            controls
            className="video-element"
            poster={video?.poster}
          />
          <div className="player-overlay">
            <div className="controls">
              <button
                onClick={togglePlay}
                className={`btn play-btn ${isPlaying ? 'playing' : ''}`}
              >
                {isPlaying ? <Pause size={32} /> : <Play size={32} />}
              </button>
              <button onClick={toggleMute} className="btn volume-btn">
                {isMuted || volume === 0 ? <VolumeX size={20} /> : <Volume2 size={20} />}
              </button>
              <select
                value={quality}
                onChange={(e) => {
                  setQuality(e.target.value);
                  fetchStream(e.target.value);
                }}
                className="quality-select"
              >
                {qualities.map((q) => (
                  <option key={q} value={q}>
                    {q}
                  </option>
                ))}
              </select>
              <button onClick={toggleFullscreen} className="btn fullscreen-btn">
                {isFullscreen ? <Minimize size={20} /> : <Maximize size={20} />}
              </button>
            </div>
            <div className="stream-info">
              <div className="info-item">
                <Hd size={16} />
                <span>Signed URL: KEY1..KEY8</span>
              </div>
              <div className="info-item">
                <span>Engine: FebPlayer / ExoPlayer</span>
              </div>
              <div className="info-item">
                <span>User-Agent: FebPlayer</span>
              </div>
            </div>
          </div>
        </div>

        <div className="video-details">
          <h2>{video?.title}</h2>
          <p>{video?.description}</p>
          <div className="details-grid">
            <div className="detail-item">
              <span className="label">Year</span>
              <span className="value">{video?.year}</span>
            </div>
            <div className="detail-item">
              <span className="label">Rating</span>
              <span className="value">{video?.rating}</span>
            </div>
            <div className="detail-item">
              <span className="label">Duration</span>
              <span className="value">{video?.duration} min</span>
            </div>
            <div className="detail-item">
              <span className="label">Type</span>
              <span className="value">{video?.type}</span>
            </div>
            <div className="detail-item">
              <span className="label">Quality List</span>
              <span className="value">{video?.qualityList}</span>
            </div>
            <div className="detail-item">
              <span className="label">VIP</span>
              <span className="value">{video?.isVip ? 'Yes' : 'No'}</span>
            </div>
          </div>
          {video?.genres && video.genres.length > 0 && (
            <div className="genres">
              {video.genres.map((g) => (
                <span key={g} className="genre-tag">{g}</span>
              ))}
            </div>
          )}
        </div>
      </div>

      <div className="stream-url-display">
        <h3>Signed Stream URL (CDN)</h3>
        <div className="url-box">
          <code>{streamUrl || 'Loading...'}</code>
          <button
            onClick={() => {
              navigator.clipboard.writeText(streamUrl || '');
            }}
            className="btn btn-small copy-btn"
          >
            Copy
          </button>
        </div>
        <p className="url-note">
          Format: https://sz-hk1.shegu.net:8443/vip/p4/...?KEY1=..&KEY2=..&KEY7=febbox_video_quality_list_v3&KEY8=..
        </p>
      </div>
    </div>
  );
}
