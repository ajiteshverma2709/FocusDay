# FocusDay

> **A peaceful, 100% offline Daily Reset Routine Tracker, Pomodoro & Countdown Timer, Ambient Sound Studio, and Aesthetic Flip Clock — built natively for macOS, Android 12+, Windows, and Linux.**

---

## Why FocusDay?
- **Privacy & Security First:** Zero `INTERNET` permission, zero analytics, zero accounts, and zero cloud tracking. Your routines, notes, and streaks never leave your device.
- **Daily Auto-Reset:** Checkboxes automatically reset at midnight while saving your daily completion history and streak. Includes **Step Back (-1)** and **Reset to Day 1** controls if you ever want to start fresh.
- **Pomodoro + Timer + Stopwatch:** Quick-switch `25/5`, `50/10`, and `90/15` Pomodoro presets, custom countdown timers, stopwatch, and 1-click timers directly on your routine tasks.
- **Liquid Glass UI & Glass Icons:** Choose between **Liquid Glass**, **Soft Aurora**, and **Minimal Matte** with toggleable glossy Glass Icon badges.
- **Peaceful Backgrounds & Built-In Focus Music:**
  - **5 Scenic Themes:** *Misty Forest*, *Warm Sunset*, *Starry Night*, *Rainy Evening*, and *Zen Slate* — plus **Custom Image** support with an adjustable dim slider.
  - **Real-Time Synthesized Soundscapes:** *Lo-Fi Pad*, *Soft Rain*, *Warm Noise*, and *Forest Breeze* (synthesized offline with zero external audio files required), plus **Custom Audio** playback.
- **Fullscreen Flip Clock Screensaver:** Split-flap clock with `12h / 24h`, `Seconds`, **Classic Matte** / **Scenic Glass** modes, and auto-idle activation on macOS.

---

## Repository Structure

```text
FocusDay/
├── macos/                     # Native SwiftUI + AppKit app (arm64 macOS 13+)
├── android/                   # Native Kotlin + Jetpack Compose app (Android 12+ / API 31+)
├── desktop/                   # Cross-platform Electron app for Windows & Linux
└── .github/workflows/         # Automated multi-platform CI & release builds
```

---

## Building from Source

### macOS (`macos/`)
Requires Xcode Command Line Tools (`swiftc`).
```bash
cd macos
chmod +x build.sh
./build.sh
open FocusDay.app
```

### Android 12+ (`android/`)
Supports Android 12 (API 31) and newer (`minSdk = 31`). Built with JDK 17 and Android SDK Platform 36 (`compileSdk = 36`, `targetSdk = 36`). The APK targets current Android behavior while remaining installable on API 31+ devices.
```bash
cd android
./gradlew assembleDebug
# APK output: android/app/build/outputs/apk/debug/app-debug.apk
```

### Windows & Linux (`desktop/`)
Requires Node.js 20+.
```bash
cd desktop
npm install
npm start          # Run locally
npm run build:win  # Build Windows .exe (NSIS + Portable)
npm run build:linux # Build Linux .AppImage & .deb
```

---

## Automated Releases (GitHub Actions)
Pushing a version tag (e.g. `v1.0.0`) automatically triggers [`.github/workflows/release.yml`](.github/workflows/release.yml) to build artifacts for **macOS**, **Android 12+**, **Windows**, and **Linux**.

---

## License
MIT License — see [LICENSE](LICENSE).
