# ReelGuard

**ReelGuard** is a Flutter + native Android app that automatically detects when you are watching short-form videos (Reels, Shorts, TikToks, Spotlight) across social media apps, displays a live draggable reel counter on top of the screen, alerts you with sound and vibration as you approach your daily limit, and blocks reels or apps based on your configured schedule, watch timer, and active days of the week.

---

## Features

### 1. Automatic Social App Detection & Floating Reel Counter
- Automatically detects when you enter short-form video feeds across supported social media apps using an Android `AccessibilityService`.
- Displays a **draggable floating counter pill** (`TYPE_APPLICATION_OVERLAY`) on top of the active app showing:
  - Detected platform badge (e.g., `IG Reels`, `YT Shorts`, `TikTok`)
  - Live daily count vs. your daily limit (e.g., `12 / 20`)
  - Color-coded status shifts: **normal** → **amber** when approaching your limit → **red** when the limit is reached
- Automatically clears the floating overlay when you leave Reels, switch apps, return to the Home screen, or open ReelGuard.
- Uses content-signature deduplication and dwell cooldowns so each reel is counted once without double-counting scroll jitter.

### 2. Configurable Daily Blocking Schedule & Watch Timer
- **Daily Blocking Time Window:** Set a start and end time to automatically block reels or apps during focus or sleep hours. Supports **overnight windows** that wrap past midnight (e.g., `10:00 PM – 7:00 AM`).
- **Daily Watch Timer Cap:** Set a daily watch-time budget (`5–120 minutes`, with quick `15m / 30m / 45m / 60m` presets) that tracks active seconds spent watching reels and blocks once reached.
- **Two Blocking Modes:**
  - **Block Reels Only** *(default)*: Displays a full-screen blocker shield and navigates back out of Reels so you can still use DMs and normal feeds.
  - **Block Entire App:** Displays the blocker shield and exits the social app to the Android Home screen.

### 3. Day-of-the-Week Blocking Configuration
- Choose exactly which days of the week (`M T W T F S S`) blocking rules are enforced.
- Includes one-tap presets for **Weekdays**, **Weekends**, and **Every Day**.
- Reel counting continues every day so your 7-day activity stats stay complete even on days off.

### 4. Daily Reel Limit with Approaching Sound & Vibration Alerts
- Configure your daily reel limit (`5–200 reels/day`) with an optional **Auto-Block When Limit Reached** toggle.
- Set an **approaching warning threshold** (e.g., start alerting when `<= 5 reels` remain).
- **Configurable Alert Sound:** Choose between `Chime`, `Quick Beep`, or `Urgent Alarm`.
- **Configurable Vibration Patterns:** Choose between `Gentle`, `Double Pulse`, or `Strong`.
- Includes **Test Sound & Vibration** and **Preview Floating Counter (5s)** buttons directly in the app.

### 5. Dashboard & 7-Day Activity Tracking
- Live radial progress gauge showing today's reel count, active guarding status, watch time, and remaining reels.
- Per-app breakdown showing which apps contributed to today's count, with automatic **Installed** badges and per-app monitoring toggles.
- 7-day bar chart with automatic midnight rollover and local persistence.
- Built-in **Simulate +1 Reel** and **Reset** diagnostic tools for testing alert thresholds and blocks without opening a social app.

---

## Supported Social Media Apps

| App | Feed Detected | Android Package(s) |
| --- | --- | --- |
| **Instagram** | Instagram Reels | `com.instagram.android` |
| **YouTube** | YouTube Shorts | `com.google.android.youtube` |
| **TikTok** | For You / Following feed | `com.zhiliaoapp.musically`, `com.ss.android.ugc.trill` |
| **Facebook / Lite** | Facebook Reels | `com.facebook.katana`, `com.facebook.lite` |
| **Snapchat** | Spotlight | `com.snapchat.android` |
| **X (Twitter)** | Immersive Video | `com.twitter.android` |

---

## Architecture

ReelGuard combines a **Flutter (Material 3)** UI with a **native Android (Kotlin)** background engine so counting, overlays, alerts, and blocking continue reliably even when the Flutter UI is closed.

```text
Flutter UI (Dart)                         Native Android Engine (Kotlin)
├── Dashboard / Schedule / Alerts   <──>  MainActivity (MethodChannel + EventChannel)
├── ReelGuardController                   ├── ReelGuardStorage (SharedPreferences + 7-day rollover)
└── ReelGuardBridge                       ├── ReelAccessibilityService (background monitor + watch timer)
                                          │     ├── ReelDetector (bounded accessibility tree & scroll dedup)
                                          │     ├── OverlayController (singleton floating pill & blocker shield)
                                          │     └── AlertController (ToneGenerator + VibrationEffect)
                                          └── ReelEventBus (live stats push to Flutter)
```

### Project Structure

```text
lib/
├── main.dart                          # App shell, 3-tab navigation, lifecycle permission sync
├── theme/app_theme.dart               # Dark Material 3 theme & color palette
├── models/reel_guard_models.dart      # Settings, DailyStats, SocialAppMeta, rule evaluators
├── services/reel_guard_bridge.dart    # MethodChannel & EventChannel client
├── state/reel_guard_controller.dart   # ChangeNotifier state controller
├── screens/
│   ├── dashboard_screen.dart          # Live gauge, per-app breakdown, 7-day chart, diagnostics
│   ├── schedule_screen.dart           # Block mode, weekdays, schedule window, watch timer, apps
│   └── alerts_screen.dart             # Daily limit, approaching alerts, sound/vibration, overlay preview
└── widgets/
    ├── permission_setup_card.dart     # Guided Accessibility & Overlay permission setup card
    ├── reel_progress_ring.dart        # Custom radial progress gauge
    └── weekly_chart.dart              # 7-day reel activity bar chart

android/app/src/main/kotlin/com/reelguard/reel_guard/
├── MainActivity.kt                    # Flutter platform channel bridge & lifecycle cleanup
├── ReelAccessibilityService.kt        # Background detection, watch timer, alerts & blocking
├── ReelDetector.kt                    # Per-app Reels/Shorts detection & deduplication
├── OverlayController.kt               # Process-wide singleton floating pill & blocker overlay
├── AlertController.kt                 # Notification tone & vibration waveform controller
├── ReelGuardConfig.kt                 # Models, schedule/limit evaluation & SharedPreferences store
└── ReelEventBus.kt                    # Main-thread EventChannel broadcaster
```

---

## Quick Install (Prebuilt APK)

A compiled release APK for modern 64-bit Android phones (`arm64-v8a`) is included in this repository:

- [`compiler-apk/reel_guard-v1.0.1-arm64-v8a.apk`](compiler-apk/reel_guard-v1.0.1-arm64-v8a.apk)

### Install via Phone
1. Download `reel_guard-v1.0.1-arm64-v8a.apk` to your Android phone.
2. Tap the APK and allow **Install unknown apps** if prompted.

### Install via ADB
```bash
adb install -r compiler-apk/reel_guard-v1.0.1-arm64-v8a.apk
```

### First-Time Android Setup
1. Open **ReelGuard** and tap **Enable** on both items in the setup card:
   - **Accessibility Service** — required to auto-detect social apps, count reels, and enforce blocks.
   - **Display Over Other Apps** — required to show the floating reel counter and full-screen blocker shield.
2. **Android 13+ sideload note:** If Android greys out Accessibility Service with a *"Restricted settings"* message:
   - Open **Android Settings → Apps → ReelGuard → ⋮ (top right) → Allow restricted settings**.
   - Return to **Accessibility** settings and enable **ReelGuard Reel Detector & Blocker**.

---

## Building from Source

### Prerequisites
- Flutter SDK `3.50+` (Dart `3.14+`)
- Android SDK (compile/target SDK `36`, min SDK `24` / Android 7.0+)
- Java 17

### Run & Test
```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

### Build Release APK / Split APKs / App Bundle
```bash
# Universal release APK
flutter build apk --release

# Smaller per-ABI release APKs (arm64-v8a, armeabi-v7a, x86_64)
flutter build apk --release --split-per-abi

# Android App Bundle for Google Play
flutter build appbundle --release
```

### Release Signing (Optional for Google Play)
By default, release builds fall back to debug signing so APKs can be sideloaded immediately. To sign with your own upload keystore, create `android/key.properties` (ignored by Git):

```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=upload
storeFile=upload-keystore.jks
```

---

## Permissions & Privacy

| Permission | Purpose |
| --- | --- |
| `BIND_ACCESSIBILITY_SERVICE` | Detects active social media apps and short-form video feeds, counts reels, and navigates away when blocked. |
| `SYSTEM_ALERT_WINDOW` | Draws the draggable floating reel counter pill and full-screen blocker overlay. |
| `VIBRATE` | Triggers approaching-limit and limit-reached vibration patterns. |
| `POST_NOTIFICATIONS` | Allows optional status notifications on Android 13+. |

- **100% On-Device:** All settings, reel counts, and 7-day history are stored locally in Android `SharedPreferences`. No network requests, analytics, or personal data ever leave your device.

---

## Roadmap Ideas

- Per-app reel limits and independent schedules
- Multiple blocking windows per day (e.g., Work + Bedtime)
- Strict / PIN-locked anti-cheat mode with cooldown before lowering limits
- Custom app selector for additional short-form video apps
- Mindful breathing pause / optional one-time daily snooze
- Battery optimization exemption helper for aggressive OEM background killers
