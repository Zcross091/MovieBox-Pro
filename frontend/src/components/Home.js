import React, { useState, useEffect } from 'react';
import { Link } from 'react-router-dom';
import { VideoCard } from './VideoCard';
import { Play, Star, Clock, Crown, Tv } from 'lucide-react';

const API_BASE = 'http://localhost:3000/api/v2';

export default function Home() {
  const [videos, setVideos] = useState([]);
  const [loading, setLoading] = useState(true);
  const [filter, setFilter] = useState('all');

  useEffect(() => {
    fetch(`${API_BASE}/videos?limit=20`)
      .then((r) => r.json())
      .then((data) => {
        setVideos(data.videos || []);
        setLoading(false);
      })
      .catch((err) => {
        console.error(err);
        setLoading(false);
      });
  }, []);

  const filtered = filter === 'all'
    ? videos
    : filter === 'vip'
    ? videos.filter((v) => v.isVip)
    : videos.filter((v) => !v.isVip);

  const sections = [
    { id: 'all', label: 'All', icon: <Tv size={20} /> },
    { id: 'free', label: 'Free', icon: <Play size={20} /> },
    { id: 'vip', label: 'VIP', icon: <Crown size={20} /> }
  ];

  if (loading) {
    return (
      <div className="page home-page">
        <div className="loading">Loading catalog...</div>
      </div>
    );
  }

  return (
    <div className="page home-page">
      <div className="page-header">
        <h1>MovieBox Pro</h1>
        <p>Stream movies and TV shows in HD, 4K, and 8K</p>
      </div>

      <div className="filter-bar">
        {sections.map((s) => (
          <button
            key={s.id}
            className={`filter-btn ${filter === s.id ? 'active' : ''}`}
            onClick={() => setFilter(s.id)}
          >
            {s.icon} {s.label}
          </button>
        ))}
      </div>

      <div className="video-grid">
        {filtered.length === 0 ? (
          <div className="empty-state">
            <Star size={48} />
            <p>No videos found</p>
          </div>
        ) : (
          filtered.map((video) => (
            <VideoCard key={video.id} video={video} />
          ))
        )}
      </div>
    </div>
  );
}
