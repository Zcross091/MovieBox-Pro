<div align="center">

# 🎬 MovieBox Pro Streaming Service

**Multi-Platform Streaming Application & API Service Architecture**  
*Built for Windows PC Desktop, Android Phone, and Android TV*

[![Build Status](https://img.shields.io/github/actions/workflow/status/Zcross091/MovieBox-Pro/build.yml?branch=main&style=for-the-badge&logo=github&logoColor=white&label=Build%20Status)](https://github.com/Zcross091/MovieBox-Pro/actions)
[![Latest Release](https://img.shields.io/github/v/release/Zcross091/MovieBox-Pro?style=for-the-badge&logo=github&logoColor=white&color=6366F1&label=Version)](https://github.com/Zcross091/MovieBox-Pro/releases/latest)
[![Total Downloads](https://img.shields.io/github/downloads/Zcross091/MovieBox-Pro/total?style=for-the-badge&logo=github&logoColor=white&color=10B981&label=Downloads)](https://github.com/Zcross091/MovieBox-Pro/releases)
[![Visitors](https://api.visitorbadge.io/api/visitors?path=Zcross091%2FMovieBox-Pro&countColor=%236366F1&style=for-the-badge&label=Visitors)](https://github.com/Zcross091/MovieBox-Pro)
[![Platforms](https://img.shields.io/badge/Platforms-Android%20%7C%20Android%20TV%20%7C%20Windows%20PC-007ACC?style=for-the-badge&logo=flutter&logoColor=white)](https://github.com/Zcross091/MovieBox-Pro/releases/latest)

---

</div>

A working re-implementation of the MovieBox Pro streaming architecture based on analysis
of the Android APK `MovieBoxPro_2026-12-25-20-48_26.1225.20_236_webRelease.apk`.

## What This Is

This is a full-stack prototype that implements the API, session encryption, stream
signing, and playback flow discovered in the MovieBox Pro APK. It includes:

- **Backend** (Node.js/Express): API v2 server with AES-GCM session encryption,
  signed CDN URL generation, video catalog, and HLS manifests
- **Frontend** (React): Web client for browsing, authentication, and video playback
- **Mobile & Desktop** (Flutter): Multi-platform application supporting Android Phone, Android TV, and Windows PC Desktop
- **Documentation**: Full architecture breakdown based on the APK analysis

## Quick Start

### 1. Backend

```bash
cd MovieBoxPro-Service/backend
npm install
npm start
```

Server starts on `http://localhost:3000`.

### 2. Frontend

```bash
cd MovieBoxPro-Service/frontend
npm install
npm start
```

### 3. Mobile & Desktop App (Flutter)

```bash
cd MovieBoxPro-Service/mobile
flutter pub get

# Run on Windows PC
flutter run -d windows

# Run on Android / TV
flutter run -d <device>
```

## Demo Credentials

- Email: `demo@movieboxpro.app`
- Password: `demo123`
- VIP: Yes

## Key Architecture Features

| Feature | Implementation |
|---|---|
| API | REST v2 with Retrofit/OkHttp + RxJava |
| Session encryption | AES-GCM (KeyStore: `moviebox_api_v2_aes`, `moviebox_api_v2_rsa`) |
| Session storage | SharedPreferences: `session_key`, `uid_v2_exp`, `sk_ver` |
| Stream URLs | Signed CDN URLs with `KEY1`..`KEY8` parameters |
| Playback engines | ExoPlayer / Media3 **or** FebPlayer (VLC + FFmpeg + live555) |
| Local forwarder | FebHttpsForwarder on `127.0.0.1:<random_port>` for cast |
| HLS/DASH | `master.m3u8`, `index.m3u8`, `mpd.php` |
| Downloads | Room DB + FFmpegKit segment merge |
| Subtitles | OpenSubtitles XML-RPC, srt.shegu.net conversion API |
| Cast | AirPlay, DLNA, mDNS, NanoHTTPD |

## Project Layout

```
MovieBoxPro-Service/
├── backend/        # Node.js/Express API server
├── frontend/       # React web client
├── mobile/         # Flutter multi-platform app (Android Phone, TV, Windows PC)
└── docs/           # ARCHITECTURE.md
```

## Source

The architecture was derived from static analysis of:
- `MovieBoxPro_2026-12-25-20-48_26.1225.20_236_webRelease.apk` (194 MB)
- jadx-core 1.5.6 decompilation (33,786 classes, 214,440 methods)
- REA native export inspection
- AndroidManifest.xml and APK signature analysis

Full inventory saved to `streams.txt` in the parent LazorBeak directory.

## License

This is a research/reimplementation project based on static APK analysis.
The original MovieBox Pro trademarks and content belong to their respective owners.
