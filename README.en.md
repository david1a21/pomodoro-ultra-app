<p align="center">
  <a href="README.md">简体中文</a> · <b>English</b>
</p>

<div align="center">

<img src="build_assets/icon-1024.png" width="112" height="112" alt="Focus Ultra icon">

# Focus Ultra

> Give your time to what matters.  
> **Pomodoro timer × learning analytics × AI reviews × garden companions × cross-device sync** — a warm personal study workspace.

The same web core runs on Web, Android, iOS, Windows, and macOS. It supports saving a session as soon as it ends, asking before a break, weekly reports, share cards, white noise, a garden shop, an AI study buddy with your own API key, WebDAV sync, and optional watch heart-rate integration.

[![Platform](https://img.shields.io/badge/platform-Web%20%7C%20Android%20%7C%20iOS%20%7C%20Windows%20%7C%20macOS-ff8a3d)]()
[![Version](https://img.shields.io/badge/web-2.23.31-2ea44f)]()
[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](https://www.gnu.org/licenses/gpl-3.0)
[![Local First](https://img.shields.io/badge/data-local--first-8b5cf6)]()
[![PRs Welcome](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)]()

</div>

<p align="center">
  <img src="docs/screenshots/focus.png" width="300" alt="Focus Ultra timer screen">
</p>

---

## Contents

- [Highlights](#highlights)
- [Screenshots](#screenshots)
- [Features](#features)
- [Project Structure](#project-structure)
- [Quick Start](#quick-start)
- [Building Installers](#building-installers)
- [HTML Hot Updates](#html-hot-updates)
- [Data Sync and Privacy](#data-sync-and-privacy)
- [Watch and Health APIs](#watch-and-health-apis)
- [Open-Source Notes](#open-source-notes)
- [Contributing](#contributing)
- [License](#license)

## ✨ Highlights

| | |
| --- | --- |
| 🍅 **Focus and rest as separate loops** | Absolute timestamps prevent background timer drift. Sessions are saved immediately, and the app asks before starting a break; break time never enters focus statistics. |
| 📊 **Every minute has context** | Real focus sessions, manually checked tasks, and written reviews are stored separately. Calendars, trends, weekly reports, milestones, and share cards are available. |
| 🌱 **A little companionship** | A tomato garden, pet companions, theme shop, white noise, achievements, and a virtual study room make feedback less cold than raw numbers. |
| 🤖 **AI study buddy with your key** | Supports reviews, plans, weekly reports, and natural-language actions. Generated content is persisted, and your API key can be encrypted on-device before sync. |
| ☁️ **Your data stays under your control** | Use Jianguoyun/WebDAV or the optional self-hosted account service. Merging is based on stable IDs, timestamps, and field-level rules rather than the author’s server. |
| 🌐 **Chinese/English UI switching** | Choose System, 简体中文, or English under **Me → Appearance & Extensions → Language**. Navigation, Focus, Stats, Garden, Shop, Settings, and common dialogs share the same preference. |
| ⌚ **Phone, desktop, and watch extensions** | Capacitor and Electron shells support hot updates, Android native bridges, Xiaomi wearable integration, and heart-rate matching. |

## 📸 Screenshots

> The screenshots below use demo data. The interface continues to evolve.

<table>
  <tr>
    <td align="center" width="33%">
      <img src="docs/screenshots/focus.png" width="220" alt="Timer screen"><br>
      <b>Timer</b><br>
      <sub>Pomodoro, task intent, daily quote</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/screenshots/stats.png" width="220" alt="Analytics screen"><br>
      <b>Analytics</b><br>
      <sub>Seven-day trend, time distribution, calendar</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/screenshots/garden.png" width="220" alt="Garden screen"><br>
      <b>Garden</b><br>
      <sub>Seasonal scenes, visitor index, growth feedback</sub>
    </td>
  </tr>
  <tr>
    <td align="center">
      <img src="docs/screenshots/shop.png" width="220" alt="Shop screen"><br>
      <b>Shop</b><br>
      <sub>Colors, sounds, rings, companion cosmetics</sub>
    </td>
    <td align="center">
      <img src="docs/screenshots/ai-coach.png" width="220" alt="AI coach screen"><br>
      <b>AI Coach</b><br>
      <sub>Chat, reviews, plans, and weekly reports</sub>
    </td>
    <td align="center">
      <img src="docs/screenshots/share.png" width="220" alt="Share studio"><br>
      <b>Share Studio</b><br>
      <sub>Multiple ratios and report templates</sub>
    </td>
  </tr>
  <tr>
    <td align="center">
      <img src="docs/screenshots/pet.png" width="220" alt="Pet house"><br>
      <b>Pet House</b><br>
      <sub>Growth, interaction, achievements, settings</sub>
    </td>
    <td align="center">
      <img src="docs/screenshots/heart-rate.png" width="220" alt="Heart-rate records"><br>
      <b>Heart Rate</b><br>
      <sub>Average, maximum, and minimum rate during focus</sub>
    </td>
    <td align="center">
      <img src="docs/screenshots/sync.png" width="220" alt="Cloud sync settings"><br>
      <b>Cloud Sync</b><br>
      <sub>Bidirectional WebDAV merge and updates</sub>
    </td>
  </tr>
</table>

<p align="center">
  <img src="docs/screenshots/desktop.png" width="860" alt="Desktop wide-screen layout">
</p>

## Features

### Focus and breaks

- Timing is based on an absolute end timestamp, so returning from the background, lock screen, or system sleep can be corrected automatically.
- Focus duration, short breaks, long breaks, cycle count, daily goals, vibration, and sound settings are configurable.
- When a focus session ends naturally, it is **saved immediately**, after which the app asks whether to start a short or long break. A break never starts without confirmation.
- Break time is excluded from focus duration, statistics, weekly reports, and learning trends.
- Abnormal exits can recover from local state. Mutex protection prevents duplicate completion and fast-skip paths from creating duplicate records.

### Records, analytics, and sharing

- Real focus sessions, manual task check-offs, and written reviews are stored separately so task or review counts are not misreported as study time.
- Records can include tasks, tags, focus mode, notes, reviews, start/end times, and heart-rate fields.
- Calendar details, seven-day trends, weekly reports, milestones, achievements, share cards, and image export are included.
- Records merge by stable ID, which supports multi-device sync and historical imports.

### Personalization and companionship

- Multiple themes, skins, color schemes, desktop widget styles, and share templates.
- White noise, ambient audio, animated pets, a garden, a shop, achievements, and a simulated study room.
- Mobile layouts are adapted for small screens, safe areas, keyboard avoidance, and native interactions.

### AI features

- Bring your own API key for DeepSeek, Kimi, Qwen, Zhipu GLM, OpenAI-compatible endpoints, and others.
- AI can generate focus reviews, plans, weekly reports, study suggestions, and short study-room replies.
- Generated results are persisted and remain available after reopening the app.
- API keys stay on-device. When cloud sync is enabled, the sync password encrypts the key on-device before it is included in synced data; keys are never uploaded in plaintext.

### Sync and extensibility

- Jianguoyun and other standard WebDAV services are supported, with merging by record ID, update time, and field-level rules.
- `sync-worker/` contains an optional self-hosted account service using Cloudflare Worker and D1.
- The Android shell uses Capacitor plugins for native HTTP, status-bar control, files, the watch bridge, and health authorization.
- Front-end resources can be hot-updated through a single-file HTML source, with IndexedDB caching, version comparison, startup checks, and rollback on failure.

## Project Structure

```text
.
├── web/                     # Web frontend and hot-update payload
│   ├── index.html           # Web entry, startup loader, and base structure
│   └── assets/payload/      # app.js, app.css, version.json, audio, etc.
├── mobile/                  # Capacitor mobile projects
│   ├── www/                 # Generated from web/; do not edit by hand
│   ├── android/             # Android native project and plugins
│   └── ios/                 # iOS native project
├── desktop/                 # Electron desktop shell
├── sync-worker/             # Optional Cloudflare Worker account/sync service
├── tools/                   # Build, packaging, sync, and test scripts
├── build_assets/            # App icons and brand assets
└── .github/workflows/       # GitHub Actions workflows
```

> `mobile/www/`, `node_modules/`, build output, signing files, and local SDKs are not committed. Sync them from `web/` after cloning.

## Quick Start

### 1. Run the web version

Requires Python 3.8+:

```bash
git clone https://github.com/david1a21/pomodoro-ultra-app.git
cd pomodoro-ultra-app/web
python3 -m http.server 8080
```

Open <http://localhost:8080>.

The web build provides most UI and local features. Due to browser CORS and native capability limits, direct WebDAV requests, the watch bridge, native file access, and installed-app hot updates require a desktop or mobile shell.

### 2. Build a single-file web/hot-update package

```bash
python3 tools/build_single.py
```

Outputs are in `dist/`:

- `dist/专注一下Ultra.html`: complete single-file web build.
- `dist/update.html`: single-file hot-update source for the in-app updater.

### 3. Syntax checks

```bash
node --check web/assets/payload/app.js
node --check tools/_sport_sync.js
```

For changes to timestamps, exercise/heart-rate matching, or break filtering, add regression tests for seconds/milliseconds, cross-day intervals, break records, and duplicate records.

## Building Installers

### Android

Requirements:

- Node.js 20+
- JDK 17
- Android SDK; see `mobile/android/variables.gradle` for SDK versions
- The Gradle wrapper downloads Gradle automatically

```bash
cd mobile
npm ci

mkdir -p www
rsync -a --delete --exclude upd ../web/ www/

npx cap sync android

cd android
./gradlew assembleRelease
```

The APK is usually generated at:

```text
mobile/android/app/build/outputs/apk/release/
```

Without `keystore.properties` and `release.keystore`, Gradle produces an unsigned release APK. For public distribution, sign it with your own certificate and keep the keystore, alias, and passwords secure.

#### Xiaomi Wearable SDK

The Android project contains Redmi Watch / Xiaomi wearable integration and depends on:

```text
mobile/android/app/libs/xms-wearable-lib_1.4_release.aar
```

This AAR belongs to Xiaomi’s wearable open platform and is not committed directly. Obtain the matching version from Xiaomi’s official developer platform and place it at the path above. If watch integration is not needed, remove `WatchBridgePlugin`, the Gradle dependency, and front-end bridge entry points before building.

### iOS

Requirements:

- macOS and Xcode; recent native glass APIs require a new iOS SDK. Follow the Xcode version used in CI.
- CocoaPods
- Node.js 20+

```bash
cd mobile
npm ci
mkdir -p www
rsync -a --delete --exclude upd ../web/ www/
npx cap sync ios

cd ios/App
pod install
open App.xcworkspace
```

Select your own Development Team in **Signing & Capabilities**, then run on a device or archive. CI builds an unsigned IPA by default; it must be signed before installation on a normal iPhone.

### Windows and macOS desktop

```bash
python3 tools/build_desktop.py
```

The script prepares Electron runtimes and produces Windows x64, macOS x64, and macOS arm64 archives. macOS packages are ad-hoc signed locally; on first launch, right-click the app and choose **Open**.

## HTML Hot Updates

The in-app entry is **Me → Version & Hot Update**.

The updater supports:

- Directory update sources: `version.json` + `app.js` + `app.css`
- Single-file sources: an HTML payload containing base64-encoded JS/CSS
- IndexedDB persistence, version comparison, pre-update backup, and startup rollback

### Localized release notes

`version.json` remains backward compatible with a plain string `notes`. To provide localized update text, use `localizedNotes`:

```json
{
  "version": "2.23.33",
  "notes": "Fallback release note",
  "localizedNotes": {
    "zh-CN": "中文更新说明",
    "en-US": "English release notes"
  }
}
```

The web/hybrid interface language can be switched under **Me → Appearance & Extensions → Language**, or by setting `localStorage.pomo_lang`. The client otherwise follows the system language and falls back to Chinese or English. Update banners, release notes, and updater status strings use the same preference.

To publish an update:

1. Change resources under `web/assets/payload/`.
2. Update the version and release notes in `web/assets/payload/version.json`; `tools/build_single.py` reads the version automatically.
3. Run `python3 tools/build_single.py`.
4. Deploy `dist/update.html` to your static host or update service.
5. Enter the update source URL in the app’s update settings.

> After forking, replace the default update source so your builds do not check the original author’s endpoint. The default URL appears in `web/index.html`, `tools/build_single.py`, and the update module in `app.js`.

## Data Sync and Privacy

### Local data

Focus sessions, tasks, settings, achievements, theme state, and AI-generated content are stored locally in the browser/WebView by default. Uninstalling the app or clearing app data may delete unsynced content; export regularly or enable cloud sync.

### WebDAV sync

Enter the WebDAV URL, account, and app password under **Me → Cloud Sync**. For Jianguoyun, use an app-specific password rather than the web login password.

The conservative merge strategy includes:

- Union of session records by ID.
- Tasks, tags, modes, and cosmetics by update time or collection-specific rules.
- Larger values for numeric balances such as tomato coins.
- Settings replacement only when the cloud version is newer.
- Field-level merging for heart-rate samples and statistics.

### Self-hosted account sync service

`sync-worker/` provides optional account and sync APIs. Create a Cloudflare D1 database, execute `schema.sql`, and set the first-registration code with a Wrangler secret:

```bash
cd sync-worker
npx wrangler@3 d1 execute pomodoro-ultra-sync --remote --file=schema.sql
npx wrangler@3 secret put SETUP_CODE
npx wrangler@3 deploy
```

### AI and health data

- AI requests are sent directly from the client to the model provider selected by the user. Review that provider’s privacy policy and billing rules.
- Xiaomi health authorization tokens are stored in Android native local storage and requests go directly to the corresponding health service; this project does not provide an author-operated relay server.
- Heart-rate, sleep, exercise, and other health data are for personal recording and statistics only and are not medical advice.

## Watch and Health APIs

Android includes two optional capabilities:

1. **Xiaomi wearable integration**: exchanges timer state, settings, and heart-rate data with supported Redmi Watch/Vela quick apps.
2. **Exercise heart-rate matching**: after authorization, reads exercise and heart-rate samples and matches average, maximum, and minimum heart rate to focus intervals.

Authorization flows, timestamp units, pagination, and health response formats may change across devices, OS versions, Xiaomi Health versions, and server APIs. These integrations depend on non-stable vendor interfaces and may stop working after official changes.

Records from phone, desktop, cloud sync, or manual entry can participate in heart-rate matching as long as they have restorable start/end times and represent valid focus intervals. Break intervals are not counted as focus time.

## Open-Source Notes

- This is an independent open-source project maintained by a student developer. It is not officially affiliated with or endorsed by Pomodoro, Jianguoyun, Xiaomi, Redmi, Apple, Google, Capacitor, Electron, or related products/platforms.
- Xiaomi, Redmi, Jianguoyun, DeepSeek, Kimi, and other names, trademarks, and service interfaces belong to their respective owners.
- Third-party dependencies, audio, icons, fonts, SDKs, and platform assets remain under their own licenses and terms. If a directory or file includes a separate LICENSE or copyright notice, that notice takes precedence.
- This repository does not contain Android signing keys, WebDAV app passwords, AI API keys, or vendor service secrets. Keep signing certificates and account credentials secure.
- Because the project includes unofficial platform interfaces and local data processing, use it within your own devices, accounts, and applicable regulations.

## Contributing

Issues and pull requests are welcome. Before submitting:

1. State the affected platform: Web, Android, iOS, Desktop, or sync service.
2. List verified paths, such as timer completion, break prompt, cloud sync, hot update, or watch connection.
3. Do not commit `node_modules/`, `build/`, `dist/`, signing files, local SDKs, personal data, or secrets.
4. For timing, sync merging, or health-data changes, add tests for timestamps, cross-day intervals, duplicate IDs, and empty data.

## License

Original code is licensed under the [GNU General Public License v3.0](LICENSE) (`GPL-3.0-only`). Third-party dependencies, SDKs, audio, icons, and assets are not automatically covered by GPL-3.0; see their directories, package metadata, and vendor license agreements.
