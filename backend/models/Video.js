/**
 * MovieBox Pro - Video Model
 * 
 * Mirrors com.movieboxpro.android.model.movie.MovieBean and TvBean
 * with getDownloadUrl(movieId, season, episode) pattern found in DEX.
 */

const crypto = require('crypto');
const { signStreamUrl } = require('../crypto/session');

// In-memory video catalog (replace with database in production)
const videos = new Map();

class Video {
  constructor({
    id, title, type = 'movie', // 'movie' or 'tv'
    description, poster, backdrop,
    year, rating, duration, genres = [],
    seasons = [], episodes = [],
    qualityList = 'febbox_video_quality_list_v3',
    isVip = false, boxType = 1
  }) {
    this.id = id;
    this.title = title;
    this.type = type; // 'movie' | 'tv'
    this.description = description;
    this.poster = poster;
    this.backdrop = backdrop;
    this.year = year;
    this.rating = rating;
    this.duration = duration; // minutes
    this.genres = genres;
    this.seasons = seasons; // For TV shows
    this.episodes = episodes; // For TV shows: { season, episode, url, ... }
    this.qualityList = qualityList;
    this.isVip = isVip;
    this.boxType = boxType; // 1 = movie, 2 = tv
    this.createdAt = Date.now();
  }

  /**
   * Get download/stream URL for a video.
   * Mirrors MovieBean.getDownloadUrl() / TvBean.getDownloadUrl() from DEX.
   */
  getDownloadUrl({ season = null, episode = null, quality = '1080p', region = 'world' }) {
    const expiry = Math.floor(Date.now() / 1000) + 3600; // 1 hour expiry
    let videoId = this.id;

    if (this.type === 'tv' && season !== null && episode !== null) {
      videoId = `${this.id}/s${season}e${episode}`;
    }

    return signStreamUrl({
      videoId,
      quality,
      expiry,
      region
    });
  }

  /**
   * Get available qualities for this video.
   */
  getQualities() {
    return ['360p', '720p', '1080p', '4K', '8K', 'org'];
  }

  static create(videoData) {
    const video = new Video(videoData);
    videos.set(video.id, video);
    return video;
  }

  static findById(id) {
    return videos.get(id);
  }

  static findAll({ type = null, isVip = null, limit = 50, offset = 0 }) {
    let results = Array.from(videos.values());

    if (type) results = results.filter(v => v.type === type);
    if (isVip !== null) results = results.filter(v => v.isVip === isVip);

    return results.slice(offset, offset + limit);
  }

  static search(query) {
    const q = query.toLowerCase();
    return Array.from(videos.values()).filter(
      v => v.title.toLowerCase().includes(q) ||
           v.description.toLowerCase().includes(q) ||
           v.genres.some(g => g.toLowerCase().includes(q))
    );
  }

  toJSON() {
    return {
      id: this.id,
      title: this.title,
      type: this.type,
      description: this.description,
      poster: this.poster,
      backdrop: this.backdrop,
      year: this.year,
      rating: this.rating,
      duration: this.duration,
      genres: this.genres,
      seasons: this.seasons,
      episodes: this.episodes,
      qualityList: this.qualityList,
      isVip: this.isVip,
      boxType: this.boxType,
      qualities: this.getQualities(),
      createdAt: this.createdAt
    };
  }
}

// Seed catalog
Video.create({
  id: 'movie_001',
  title: 'Neon Shadows',
  type: 'movie',
  description: 'A cyberpunk thriller set in 2099 Neo-Tokyo.',
  poster: 'https://via.placeholder.com/300x450/0a0a0a/ffffff?text=Neon+Shadows',
  backdrop: 'https://via.placeholder.com/1280x720/0a0a0a/ffffff?text=Neon+Shadows',
  year: 2099,
  rating: 8.5,
  duration: 118,
  genres: ['Sci-Fi', 'Thriller'],
  isVip: false,
  boxType: 1
});

Video.create({
  id: 'movie_002',
  title: 'Quantum Heist',
  type: 'movie',
  description: 'A crew attempts to steal a quantum computer from a lunar base.',
  poster: 'https://via.placeholder.com/300x450/1a1a2e/ffffff?text=Quantum+Heist',
  backdrop: 'https://via.placeholder.com/1280x720/1a1a2e/ffffff?text=Quantum+Heist',
  year: 2105,
  rating: 7.9,
  duration: 132,
  genres: ['Action', 'Sci-Fi'],
  isVip: true,
  boxType: 1
});

Video.create({
  id: 'tv_001',
  title: 'Starlight Station',
  type: 'tv',
  description: 'Life aboard the first interstellar trading station.',
  poster: 'https://via.placeholder.com/300x450/2d3436/ffffff?text=Starlight+Station',
  backdrop: 'https://via.placeholder.com/1280x720/2d3436/ffffff?text=Starlight+Station',
  year: 2110,
  rating: 8.8,
  duration: 45,
  genres: ['Drama', 'Sci-Fi'],
  seasons: [
    { season: 1, name: 'First Contact', episodeCount: 10 },
    { season: 2, name: 'The Rim Wars', episodeCount: 12 }
  ],
  episodes: [
    { season: 1, episode: 1, title: 'Docking Bay', duration: 44 },
    { season: 1, episode: 2, title: 'Black Market', duration: 46 },
    { season: 2, episode: 1, title: 'Border Jump', duration: 45 }
  ],
  isVip: true,
  boxType: 2
});

module.exports = { Video, videos };
