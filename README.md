<div align="center">

<img src="https://capsule-render.vercel.app/api?type=waving&color=6366f1&height=220&section=header&text=MovieBox%20Pro&fontSize=50&desc=Multi-Platform%20Streaming%20App%20%26%20API%20Service&descSize=18&descAlignY=65&fontColor=ffffff" alt="MovieBox Pro Header Banner" width="100%"/>

# 🎬 MovieBox Pro - Multi-Platform Streaming Service & Client

**Open-Source Multi-Platform Media Streaming App & API v2 Service**  
*Available for Windows PC Desktop, Android Phone, and Android TV / Google TV*

[![Build Status](https://img.shields.io/github/actions/workflow/status/Zcross091/MovieBox-Pro/build.yml?branch=main&style=for-the-badge&logo=github&logoColor=white&label=CI%2FCD%20Build)](https://github.com/Zcross091/MovieBox-Pro/actions)
[![Latest Release](https://img.shields.io/github/v/release/Zcross091/MovieBox-Pro?style=for-the-badge&logo=github&logoColor=white&color=6366F1&label=Version)](https://github.com/Zcross091/MovieBox-Pro/releases/latest)
[![Total Downloads](https://img.shields.io/github/downloads/Zcross091/MovieBox-Pro/total?style=for-the-badge&logo=github&logoColor=white&color=10B981&label=Downloads)](https://github.com/Zcross091/MovieBox-Pro/releases)
[![Visitors](https://api.visitorbadge.io/api/visitors?path=Zcross091%2FMovieBox-Pro&countColor=%236366F1&style=for-the-badge&label=Visitors)](https://github.com/Zcross091/MovieBox-Pro)
[![Platforms](https://img.shields.io/badge/Platforms-Android%20%7C%20Android%20TV%20%7C%20Windows%20PC-007ACC?style=for-the-badge&logo=flutter&logoColor=white)](https://github.com/Zcross091/MovieBox-Pro/releases/latest)
[![License](https://img.shields.io/badge/License-MIT-purple?style=for-the-badge)](LICENSE)

<br/>

### 🚀 [Download Latest Installers (Windows PC, Android Phone, Android TV)](https://github.com/Zcross091/MovieBox-Pro/releases/latest)

---

</div>

## 📌 Table of Contents

- [Overview](#-overview)
- [Supported Platforms & Download Links](#-supported-platforms--download-links)
- [Key Features & Architecture](#-key-features--architecture)
- [Tech Stack](#-tech-stack)
- [Quick Start & Building](#-quick-start--building)
  - [1. Backend API Service](#1-backend-api-service)
  - [2. Flutter Application (Windows, Android, TV)](#2-flutter-application-windows-android-tv)
  - [3. Building Production Installers](#3-building-production-installers)
- [Demo Credentials](#-demo-credentials)
- [Project Architecture & Directory Layout](#-project-architecture--directory-layout)
- [Source & Static Analysis](#-source--static-analysis)
- [License & Disclaimer](#-license--disclaimer)

---

## 📖 Overview

**MovieBox Pro Streaming Service** is a full-stack open-source implementation of a modern video streaming application and API architecture. It provides a complete end-to-end media ecosystem featuring:

- **AES-GCM Session Encryption**: Secure authentication envelopes matching `moviebox_api_v2_aes`.
- **Token-Signed CDN URLs**: Dynamic URL token signing (`KEY1`..`KEY8`) with short-lived expiry for media playback security.
- **Dual Playback Engines**: Support for ExoPlayer / Media3 and FebPlayer / FFmpeg video engines.
- **Unified Cross-Platform UI**: Built with **Flutter**, sharing 100% of business logic across Windows PC, Android phones, and Android TV.

---

## 📱 Supported Platforms & Download Links

| Platform | Installer Format | Recommended OS | Primary Controls | Direct Download |
|---|---|---|---|---|
| **Windows PC Desktop** | `movieboxpro-windows.zip` | Windows 10 / 11 (x64) | Keyboard shortcuts (<kbd>Space</kbd>, <kbd>Arrows</kbd>, <kbd>J</kbd>/<kbd>L</kbd>, <kbd>Esc</kbd>) + Mouse | [📥 Download `.zip`](https://github.com/Zcross091/MovieBox-Pro/releases/latest) |
| **Android Phone / Tablet** | `movieboxpro-phone.apk` | Android 9.0+ (API 28+) | Touchscreen & mobile gestures | [📥 Download `.apk`](https://github.com/Zcross091/MovieBox-Pro/releases/latest) |
| **Android TV / Google TV** | `movieboxpro-tv.apk` | Android TV 9.0+ | D-Pad remote control & OS media key forwarding (`movieboxpro/keys`) | [📥 Download `.apk`](https://github.com/Zcross091/MovieBox-Pro/releases/latest) |

---

## ✨ Key Features & Architecture

| Architectural Layer | Implementation Technology | Details |
|---|---|---|
| **API Protocol** | REST v2 / JSON | Retrofit / OkHttp + RxJava / Coroutines pattern |
| **Session Crypto** | AES-GCM 256-bit | KeyStore aliases `moviebox_api_v2_aes`, `moviebox_api_v2_rsa` |
| **Stream Security** | Token-Signed CDN URLs | Query parameters (`KEY1`..`KEY8`), HMAC SHA-256 tokens, expiry validation |
| **Playback Engines** | ExoPlayer / Media3 & FebPlayer | Native HLS/DASH streaming with hardware acceleration |
| **Local Forwarder** | FebHttpsForwarder | Loopback HTTP proxy on `127.0.0.1:<random_port>` for casting devices |
| **HLS / DASH Support** | `master.m3u8`, `index.m3u8`, `mpd.php` | Adaptive bitrate streaming and multi-quality resolution selection (`360p` to `8K` / `org`) |
| **Offline Downloads** | Room Database & FFmpegKit | HLS segment downloading and ts segment merging |
| **Subtitles** | VTT / SRT Conversion API | OpenSubtitles XML-RPC & srt.shegu.net conversion endpoints |

---

## 💻 Tech Stack

- **Client App**: Flutter (Dart), `provider`, `video_player`, `chewie`, `http`, `shared_preferences`.
- **Backend API Server**: Node.js, Express.js, `crypto` (AES-GCM), REST API v2.
- **CI/CD Pipeline**: GitHub Actions (`ubuntu-latest` for Android & TV APKs, `windows-latest` for Windows Desktop `.exe`).
- **Release Automation**: Automatic GitHub Releases tagging and `Latest` version publishing.

---

## ⚡ Quick Start & Building

### 1. Backend API Service

Start the backend Node.js API service locally:

```bash
cd MovieBoxPro-Service/backend
npm install
npm start
```
*Backend server runs on `http://localhost:3000/api/v2`.*

---

### 2. Flutter Application (Windows, Android, TV)

To run the application in development mode:

```bash
cd MovieBoxPro-Service/mobile
flutter pub get

# Run on Windows PC Desktop
flutter run -d windows

# Run on Android Phone or Android TV
flutter run -d <device-id>
```

---

### 3. Building Production Installers

Build standalone production installers directly from source:

#### Build Windows PC Executable (`.exe`)
```bash
cd MovieBoxPro-Service/mobile
flutter build windows --release
```
*Output directory: `mobile/build/windows/x64/runner/Release/`*

#### Build Android Phone APK (`.apk`)
```bash
cd MovieBoxPro-Service/mobile
flutter build apk --release --flavor phone
```
*Output file: `mobile/build/app/outputs/flutter-apk/app-phone-release.apk`*

#### Build Android TV APK (`.apk`)
```bash
cd MovieBoxPro-Service/mobile
flutter build apk --release --flavor tv
```
*Output file: `mobile/build/app/outputs/flutter-apk/app-tv-release.apk`*

---

## 🔑 Demo Credentials

Test the application with default credentials:

- **Email**: `demo@movieboxpro.app`
- **Password**: `demo123`
- **Subscription Tier**: VIP Enabled

---

## 📂 Project Architecture & Directory Layout

```
MovieBoxPro-Service/
├── .github/
│   └── workflows/
│       └── build.yml          # Multi-platform CI/CD (Linux & Windows matrix builds)
├── backend/
│   ├── config/keys.json       # API keys, crypto config, CDN hosts
│   ├── crypto/session.js      # AES-GCM session crypto & signed URL generator
│   ├── models/                # User & Video data models
│   ├── routes/                # API v2 session, video, and stream routes
│   └── server.js              # Express.js entry point
├── docs/
│   └── ARCHITECTURE.md        # Comprehensive technical architecture document
├── frontend/                  # Web dashboard client (React)
└── mobile/
    ├── android/               # Android & Android TV Gradle configurations
    ├── windows/               # Native Windows runner C++ scaffold
    └── lib/
        ├── main.dart          # Application entry point
        ├── api_service.dart   # API v2 HTTP client & session handler
        ├── auth_provider.dart # Auth state manager
        ├── home_screen.dart   # Responsive multi-column catalog screen
        ├── tv_keys.dart       # TV remote hardware key MethodChannel bridge
        ├── update_service.dart# In-app updater for automatic release upgrades
        └── video_player_screen.dart # Cross-platform player (Keyboard + D-Pad)
```

---

## 🔬 Source & Static Analysis

The architecture details were derived from static analysis of:
- Target APK: `MovieBoxPro_2026-12-25-20-48_26.1225.20_236_webRelease.apk` (194 MB)
- Decompilation: `jadx-core 1.5.6` (33,786 classes, 214,440 methods across 5 DEX files)
- Native Lib Analysis: `libapisecrets.so`, `libfebplayer.so`, `libfvl.so` (VLC/FFmpeg/live555), `libfebdisc.so`
- Full decompilation inventory saved to [`streams.txt`](../streams.txt).

---

## 📄 License & Disclaimer

This project is created for research, educational, and software architecture demonstration purposes.  
MovieBox Pro and related trademarks belong to their respective owners.
