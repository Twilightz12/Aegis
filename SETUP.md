# Aegis — Setup & Demo Guide

> **Beyond the Visible.** A stealth-first emergency survivability ecosystem.

This guide takes you from an empty Mac to a working live demo on an Android phone.
Follow the steps in order. Budget ~45–60 min the first time (most of it is downloads).

---

## 0. What you have

A complete Flutter app under `lib/`:

```
lib/
  main.dart                         app entry, Firebase init, permissions
  config/aegis_config.dart          tunable defaults (phrase, taps, thresholds)
  models/
    sos_packet.dart                 the emergency packet (+ compact/SMS encodings)
    channel_attempt.dart            channel types + attempt status
  services/
    secret_store.dart               local settings + DTN queue
    location_service.dart           GPS / traceability
    audio_evidence_service.dart     silent audio evidence capture
    threat_assessment_service.dart  Threat Assessment Engine (rule-based)
    survival_mode_service.dart      Ultra Survival Mode (battery-aware)
    voice_trigger_service.dart      covert always-on secret-phrase detection
    emergency_orchestrator.dart     the brain — runs the whole workflow
    comm/                           Communication Resilience Layer
      comm_channel.dart             the pluggable channel contract
      comm_resilience_layer.dart    the cascade engine
      internet_channel.dart         REAL (Firebase Firestore)
      sms_channel.dart              REAL (direct SMS)
      dtn_channel.dart              REAL (store-and-forward)
      simulated_channel.dart        mesh / LoRa / ultrasonic / satellite (SIM)
      demo_controls.dart            stage toggles to fake a blackout
  screens/
    splash_screen.dart              innocuous loader
    music_home_screen.dart          DECOY surface + covert tap reveal
    hidden_command_center.dart      the real Aegis screen
    aegis_setup_screen.dart         covert configuration
web_dashboard.html                  responder dashboard (live Firestore view)
```

**What's real vs simulated** (be honest about this when you present):

| Layer | Status |
|---|---|
| Covert tap reveal, voice phrase, stealth | ✅ Real |
| Internet (Firebase Firestore) | ✅ Real |
| SMS fallback | ✅ Real (Android) |
| GPS trail, evidence capture, threat engine, survival mode, DTN queue | ✅ Real |
| Mesh / LoRa / Ultrasonic / Satellite | ⚠️ Simulated (clearly labeled "SIM") |

---

## 1. Install the toolchain

Open **Terminal** and run these one at a time.

### 1a. Homebrew (if you don't have it)
```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

### 1b. Flutter + Git
```bash
brew install --cask flutter
brew install git
flutter --version          # confirm it works
```
If `flutter` isn't found after install, add it to your PATH (Apple Silicon):
```bash
echo 'export PATH="$PATH:/opt/homebrew/bin"' >> ~/.zshrc && source ~/.zshrc
```

### 1c. Android toolchain
- Install **Android Studio**: `brew install --cask android-studio`
- Open it once → it installs the Android SDK.
- Accept licenses and check the doctor:
```bash
flutter doctor --android-licenses
flutter doctor              # fix anything with a ✗ for Android
```

### 1d. Node + Firebase CLI (for Firestore + dashboard)
```bash
brew install node
npm install -g firebase-tools
dart pub global activate flutterfire_cli
echo 'export PATH="$PATH:$HOME/.pub-cache/bin"' >> ~/.zshrc && source ~/.zshrc
```

---

## 2. Scaffold the native platform folders

The repo has only `lib/` + `pubspec.yaml`. Generate the `android/` (and `ios/`)
projects **without overwriting your code**:

```bash
cd ~/Desktop/Aegis
flutter create . --platforms=android --org com.aegis
flutter pub get
```

This keeps all files under `lib/` and just adds the missing native folders.

---

## 3. Add Android permissions

Open `android/app/src/main/AndroidManifest.xml` and paste these **inside
`<manifest>` but above the `<application>` tag**:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.RECORD_AUDIO"/>
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
<uses-permission android:name="android.permission.SEND_SMS"/>
<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>
```

Then bump the minimum SDK (Firebase + record need it). Open
`android/app/build.gradle` and set under `defaultConfig`:

```gradle
minSdkVersion 23
```

---

## 4. Create the Firebase project (live demo data)

```bash
firebase login                 # opens browser, sign in with your Google account
cd ~/Desktop/Aegis
flutterfire configure          # pick "Create a new project" → name it "aegis-demo"
```

`flutterfire configure` will:
- create the Firebase project,
- register the Android app,
- drop `android/app/google-services.json` in place,
- generate `lib/firebase_options.dart`.

> The app calls `Firebase.initializeApp()` (no args), which works once
> `google-services.json` + the Gradle plugin are present. `flutterfire
> configure` wires the Gradle plugin automatically. If a build complains about
> the plugin, run `flutter clean && flutter pub get`.

Then enable Firestore:
1. Go to <https://console.firebase.google.com> → your project.
2. **Build → Firestore Database → Create database → Start in test mode**
   (test mode is fine for a demo; it allows open read/write for 30 days).

---

## 5. Run on your phone

1. On the Android phone: **Settings → About phone → tap "Build number" 7×**
   to enable Developer options, then enable **USB debugging**.
2. Plug the phone in, accept the "Allow USB debugging?" prompt.
3. ```bash
   flutter devices        # confirm your phone shows up
   flutter run            # builds + installs + launches
   ```
4. On first launch, **grant Microphone, Location, and SMS permissions**.

---

## 6. Wire up the responder dashboard (optional but great for demos)

1. Firebase console → **Project settings (gear) → Your apps → Web app (`</>`)**
   → register a web app → copy the `firebaseConfig` object.
2. Paste it into the top of `web_dashboard.html` (replace the `PASTE_…` values).
3. Open `web_dashboard.html` in any browser (double-click it).
4. When you trigger an emergency on the phone, the card appears here **live**,
   with location link, threat level, battery, and the movement trail.

---

## 7. First-run configuration (do this before the demo)

1. On the phone, in **Aegis Music**, tap the **"Aegis Music" header 5 times
   quickly** → the hidden command center opens.
2. Tap the **⚙ settings** icon → set:
   - **Your name** (shows to responders),
   - **Secret phrase** (e.g. `the weather is nice today`),
   - **Emergency contacts** (real numbers in `+countrycode…` format for the SMS demo).
3. Save. Voice listening restarts with your new phrase.

---

## 8. Demo script (≈3 minutes)

1. **"This looks like a music app."** Scroll the songs, tap one — it "plays".
   Nothing hints at Aegis.
2. **Covert voice trigger.** Casually say a sentence containing your secret
   phrase. *Nothing visibly happens* — that's the point. (The command center,
   if open, shows "PHRASE MATCHED".)
3. **Reveal the truth.** Tap the header 5× → hidden command center.
   - Point out the **active session**, **threat score + reasons**, and the
     **Communication Resilience Layer** showing Internet delivered ✓.
4. **Show the dashboard.** The session is live on `web_dashboard.html` with a
   map link and a growing location trail (traceability).
5. **Infrastructure failure.** In Demo Stage Controls, hit
   **"Total blackout → satellite"**, then **PANIC**. Watch it cascade:
   Internet ✗ → SMS ✗ → Mesh ✗ → LoRa ✗ → Ultrasonic ✗ → **Satellite ✓**.
6. **Total dead zone.** Turn OFF the satellite toggle too and PANIC again →
   everything fails → **DTN stores the packet** "awaiting a route" — the
   signal never gives up.
7. **Survival mode.** Mention it auto-engages under 20% battery (slower GPS,
   compact packets).

---

## Troubleshooting

- **`flutter run` fails on Firebase / Gradle plugin** → `flutter clean &&
  flutter pub get`, re-run. Ensure `minSdkVersion 23`.
- **SMS doesn't send** → SMS auto-send is Android-only; grant the SMS
  permission; use a real `+countrycode` number; emulators can't send real SMS.
- **Voice never matches** → grant Microphone permission; speak clearly; the
  match is "contains", so the whole phrase must be heard in one utterance.
  Check the "Heard:" line in the command center to see what it recognized.
- **Internet channel always fails** → Firestore not created, or still in a
  locked rules state. Use test mode for the demo.
- **Package version conflicts on `pub get`** → run `flutter pub upgrade
  --major-versions` once; the code uses stable, widely-compatible APIs.
```

---

## Notes on the architecture (for your presentation / report)

- Every transmission pathway implements one interface (`CommChannel`), so the
  simulated radios are **drop-in replaceable** with real LoRa/BLE-mesh drivers
  later — the orchestrator and UI never change. That's the whole point of the
  resilience layer.
- The `SosPacket` has a `toCompactString()` (~80 bytes) specifically so it can
  survive low-bandwidth links (SMS/LoRa/ultrasonic) — this is what gets framed
  onto a radio in a real build.
- The Threat Assessment Engine is intentionally a transparent rule-based model
  so you can explain every point of the score; it can be swapped for an ML
  model behind the same `assess()` call.
- DTN (store-and-forward) is the reason a signal is *never* dropped: when no
  live route exists, packets persist locally and re-attempt later.
