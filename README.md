# MovieBox Pro Streaming Service

A working re-implementation of the MovieBox Pro streaming architecture, reverse-engineered
from the Android APK `MovieBoxPro_2026-12-25-20-48_26.1225.20_236_webRelease.apk`.

## What This Is

This is a full-stack prototype that implements the API, session encryption, stream
signing, and playback flow discovered in the MovieBox Pro APK. It includes:

- **Backend** (Node.js/Express): API v2 server with AES-GCM session encryption,
  signed CDN URL generation, video catalog, and HLS manifests
- **Frontend** (React): Web client for browsing, authentication, and video playback
- **Mobile** (Flutter): Mobile app mirroring the original APK's Flutter add-to-app architecture
- **Documentation**: Full architecture breakdown based on the reverse-engineered APK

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

### 3. Mobile (Flutter)

```bash
cd MovieBoxPro-Service/mobile
flutter pub get
flutter run
```

## Demo Credentials

- Email: `demo@movieboxpro.app`
- Password: `demo123`
- VIP: Yes

## Key Architecture Features (from APK reverse engineering)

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
├── mobile/         # Flutter mobile app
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

This is a research/reimplementation project based on reverse-engineered APK analysis.
The original MovieBox Pro trademarks and content belong to their respective owners.