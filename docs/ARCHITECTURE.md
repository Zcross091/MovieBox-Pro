# MovieBox Pro - Architecture Documentation

This service is a working re-implementation of the architecture reverse-engineered
from the MovieBox Pro Android APK (version 26.1225.20, SHA-256:
`e73d43ecac55ad5a5a6feb106378291d6df268ed2eea4528e8547567e7fa8083`).

All design decisions below are derived from static analysis of the APK DEX files,
native ELF exports, AndroidManifest.xml, and APK signature block (see `streams.txt`
for the full inventory).

---

## 1. High-Level Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                    MovieBox Pro Client                          │
│  ┌──────────────┐  ┌──────────────┐  ┌─────────────────────┐   │
│  │  Java/Kotlin │  │   Flutter    │  │   Native Libs       │   │
│  │   (UI layer) │  │   (add-to-app│  │  • libapisecrets.so │   │
│  │   5 DEX files│  │   player)    │  │  • libfebplayer.so  │   │
│  │              │  │              │  │  • libfvl.so        │   │
│  │  Retrofit    │  │              │  │  • libfebdisc.so    │   │
│  │  + OkHttp    │  │              │  │  • FFmpegKit        │   │
│  └──────────────┘  └──────────────┘  └─────────────────────┘   │
└─────────────────────────────────────────────────────────────┘
                              │ HTTPS
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│                    MovieBox Pro API v2                          │
│  ┌──────────────┐  ┌──────────────┐  ┌─────────────────────┐   │
│  │  Session     │  │  Stream      │  │  Video Catalog      │   │
│  │  (AES-GCM)   │  │  (URL signing│  │  (Room/SQLite-like) │   │
│  │  endpoints   │  │   KEY1-KEY8) │  │                     │   │
│  └──────────────┘  └──────────────┘  └─────────────────────┘   │
└─────────────────────────────────────────────────────────────┘
                              │ HTTPS (signed CDN URL)
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│                    CDN (sz-hk1.shegu.net:8443)                  │
│  Stream segments delivered via signed URLs with KEY1..KEY8      │
└─────────────────────────────────────────────────────────────────┘
```

---

## 2. API v2 Session Layer

### Endpoints (from `com.movieboxpro.android.http.v2.session.*`)

| Endpoint | Method | Purpose |
|---|---|---|
| `/api/v2/session/create` | POST | Login, create encrypted session |
| `/api/v2/session/refresh` | POST | Refresh/extend session |
| `/api/v2/session/verify` | GET | Validate session credentials |
| `/api/v2/session/destroy` | POST | Logout, clear session |
| `/api/v2/session/keys` | GET | Return key store aliases |

### Crypto Implementation

The APK uses **AES-GCM encryption** for session envelopes:

- **Envelope format**: `[version=0x01][ivLength][IV][ciphertext+GCM tag]`
- **Algorithm**: `AES/GCM/NoPadding` with 256-bit keys
- **Key store aliases**: `moviebox_api_v2_aes`, `moviebox_api_v2_rsa`
- **Secure wiping**: Key byte arrays are zeroed with `ArraysKt.fill$default` after use
- **Session storage**: `SharedPreferences` with keys `session_key` (Base64+AES-GCM encrypted), `uid_v2_exp` (expiry timestamp), `sk_ver` (key version)

### Session Credentials (mirrors `session.j` / `SessionCredentials`)

```
sessionKey:  Base64(AES-GCM encrypt(random 32-byte key))
uid_v2_exp:  Unix timestamp string for expiry
sk_ver:      Key version string (hex)
```

---

## 3. Stream URL Signing

### CDN URL Format

The APK issues short-lived, token-signed CDN URLs:

```
https://sz-hk1.shegu.net:8443/vip/p4/2026/4/10/8/{filename}.mp4
  ?KEY1={auth_token}        // SHA-256 derived token
  &KEY2={expiry_timestamp}  // Unix expiry
  &KEY3={quality_tier}      // 15=VIP, 10=standard
  &KEY4={region}            // e.g. "world"
  &KEY5={output_filename}   // e.g. "output.mp4"
  &KEY7=febbox_video_quality_list_v3
  &KEY8={segment_count}     // expiry/60
```

### Quality Tiers

`360p`, `720p`, `1080p`, `4K`, `8K`, `org` (original/source)

### Default Quality List ID

`febbox_video_quality_list_v3`

---

## 4. Playback Engines (Dual)

The APK supports two playback engines, user-selectable via settings:
`Setting_Auto_Engine`, `Setting_exo_Engine`, `Setting_feb_Engine`

### A. ExoPlayer / Media3 (Java/Kotlin)

- HLS/DASH streaming via `androidx.media3.exoplayer`
- Offline downloads via Room entities `Download`, `HlsDownload`
- HLS segment processing via `com.movieboxpro.android.utils.m3u8.*`
- Uses FFmpegKit for segment download and merge

### B. FebPlayer (Native, Flutter add-to-app)

- `libapp.so` contains only `package:feb_player` / `package:feb_player_host`
- Native libraries: `libfebplayer.so`, `libfvl.so` (VLC + FFmpeg + live555), `libfebdisc.so` (Blu-ray/DVD/SMB)
- `FBHLSCreate`, `FBHLSSegment`, `FBVLCFramePlayer`, `FBMediaProbe::probeURL`
- `User-Agent: FebPlayer`
- HLS logs: `[HLS] web source: HTTP %d at %llu (try %d)`

---

## 5. Local Forwarder / Cast

### FebHttpsForwarder (`com.movieboxpro.android.player.feb.x0`)

- `ServerSocket(0, 64, InetAddress.getByName("127.0.0.1"))` — random port on loopback
- Accepts HTTP GET/HEAD from cast devices
- Forwards to CDN via OkHttp with retry logic
- Rewrites `Referer`/`Origin` headers
- Filters hop-by-hop headers
- URL pattern: `http://127.0.0.1:[0-9]+/[A-Za-z0-9_-]+/`

### Cast Integration

- NanoHTTPD embedded local server
- AirPlay, DLNA, mDNS via `package:feb_player/src/cast/*`
- Serves `master.m3u8`, `index.m3u8` over local HTTP

---

## 6. Backend Video Catalog

### Models (mirrors `com.movieboxpro.android.model.*`)

- `MovieBean.getDownloadUrl(movieId, season, episode)` — returns signed CDN URL
- `TvBean.getDownloadUrl(movieId, season, episode)` — TV show variant
- `BaseMediaModel.DownloadFile` — download metadata with quality
- `HlsDownload` — Room entity for offline HLS downloads

### Services

- `DownloadService` — singleton, handles HLS downloads via coroutines
- `VideoExportService` — video export/transcode
- `DownloadNotifyService` / `DownloadNotificationService` — download notifications

---

## 7. Data Flow

```
1. User login
   Client → POST /api/v2/session/create {email, password}
   Server → {sessionKey, uid_v2_exp, sk_ver, user}

2. Browse catalog
   Client → GET /api/v2/videos
   Server → [{id, title, poster, description, isVip, qualityList, ...}]

3. Select video
   Client → POST /api/v2/stream/url {videoId, quality, sessionKey, uid_v2_exp}
   Server → {streamUrl: https://sz-hk1.shegu.net:8443/...?KEY1=...&KEY2=...&KEY7=...}

4. Playback
   Client → HTTPS GET streamUrl (ExoPlayer or FebPlayer)
   CDN → video segments

5. Optional: Cast via local forwarder
   Cast device → http://127.0.0.1:<port>/path
   FebHttpsForwarder → OkHttp → CDN
```

---

## 8. Project Structure

```
MovieBoxPro-Service/
├── backend/
│   ├── server.js              # Express.js entry point
│   ├── package.json
│   ├── config/
│   │   └── keys.json          # API keys, crypto config, CDN hosts
│   ├── crypto/
│   │   └── session.js         # AES-GCM session envelopes, URL signing
│   ├── models/
│   │   ├── User.js            # User model with session management
│   │   └── Video.js           # Video catalog with getDownloadUrl()
│   └── routes/
│       ├── api.js             # Route aggregation
│       ├── session.js         # Session endpoints (create/refresh/verify/destroy/keys)
│       └── stream.js          # Stream endpoints (url/qualities/hls/proxy)
├── frontend/
│   ├── package.json
│   └── src/
│       ├── index.js           # React entry point
│       ├── index.css          # Styles
│       ├── App.js             # Router
│       └── components/
│           ├── AuthContext.js # Auth state + signed URL helper
│           ├── Login.js       # Login page
│           ├── Home.js        # Video catalog
│           ├── VideoCard.js   # Video card component
│           ├── VideoPlayer.js # Video player with signed URL
│           └── Dashboard.js   # Account/session dashboard
├── mobile/
│   ├── pubspec.yaml           # Flutter dependencies
│   └── lib/
│       ├── main.dart          # Flutter entry point
│       ├── api_service.dart   # HTTP client for API v2
│       ├── auth_provider.dart # Auth state management
│       ├── login_screen.dart  # Login UI
│       ├── home_screen.dart   # Home/browse UI
│       ├── video_player_screen.dart  # Video playback UI
│       └── dashboard_screen.dart # Account dashboard
└── docs/
    └── ARCHITECTURE.md        # This document
```

---

## 9. Running the Service

### Backend

```bash
cd MovieBoxPro-Service/backend
npm install
npm start
# Server runs on http://localhost:3000
```

### Frontend (React)

```bash
cd MovieBoxPro-Service/frontend
npm install
npm start
# Runs on http://localhost:3000 (or next available port)
```

### Mobile (Flutter)

```bash
cd MovieBoxPro-Service/mobile
flutter pub get
flutter run
# Requires Flutter SDK and Android emulator/device
```

### Demo Credentials

- Email: `demo@movieboxpro.app`
- Password: `demo123`
- VIP: Yes

---

## 10. Known Gaps (from APK analysis)

These were not fully resolved from static analysis and are placeholders in this implementation:

- Exact JSON request/response schemas beyond Retrofit annotations
- Whether KEY1 is server-issued or client-derived
- Precise AES/RSA handshake sequence for initial session establishment
- Runtime TLS pinning / certificate details
- DRM / encrypted HLS segment handling (`#EXT-X-SESSION-KEY`)
- Whether streams are proxied through NanoHTTPD for non-cast playback

---

## 11. Evidence

All architecture decisions are derived from the static analysis inventory in
`streams.txt`, which was produced by:
- jadx-core 1.5.6 decompilation of all 5 DEX files (33,786 classes, 214,440 methods)
- Native ELF export inspection via REA (`inspect_native_exports`)
- AndroidManifest.xml binary XML parsing
- APK signature inspection (v2 scheme, 1 signer)
