import React from 'react';
import { Link } from 'react-router-dom';
import { Play, Crown, Clock } from 'lucide-react';

export default function VideoCard({ video }) {
  const isVip = video.isVip;
  const qualityList = video.qualityList || 'febbox_video_quality_list_v3';

  return (
    <Link to={`/video/${video.id}`} className="video-card">
      <div className="card-thumbnail">
        <img
          src={video.poster || 'https://via.placeholder.com/300x450/0a0a0a/ffffff?text=MovieBox+Pro'}
          alt={video.title}
          loading="lazy"
        />
        <div className="card-overlay">
          <button className="btn-play" aria-label="Play">
            <Play size={28} />
          </button>
          {isVip && <span className="vip-badge"><Crown size={14} /> VIP</span>}
        </div>
        <div className="card-meta">
          <span className="quality-badge">{video.year}</span>
          {video.duration && (
            <span className="duration-badge"><Clock size={14} /> {video.duration}min</span>
          )}
        </div>
      </div>

      <div className="card-info">
        <h3 className="card-title">{video.title}</h3>
        <p className="card-description">{video.description || 'No description available.'}</p>
        <div className="card-tags">
          <span className="tag">{video.type}</span>
          <span className="tag">{video.rating || 'N/A'}</span>
          <span className="tag quality-list">{qualityList}</span>
          {video.genres && video.genres.map((g) => <span key={g} className="tag genre">{g}</span>)}
        </div>
      </div>
    </Link>
  );
}
