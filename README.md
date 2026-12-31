# Swoop IQ (iOS & Android)

Retrospective canopy flight analysis app for iOS and Android wrapping the bundled flight lab web engine.

## Cloud Builds (GitHub Actions)

Every push to `main` (or manual **Actions → Run workflow**) builds both mobile apps automatically:

- **iOS (`Build iOS App`)** — runs on `macos-15`, executes bridge tests and asset checksum verification, generates `SwoopIQ.xcodeproj` via XcodeGen, compiles for iOS Simulator and `arm64` iOS Device, and uploads **`Swoop-IQ-v0.1.0-ios-unsigned.ipa`**.
- **Android (`Build Android APK`)** — runs on `ubuntu-latest`, compiles and signs **`Swoop-IQ-v0.1.0-android.apk`** (minSdk 28, targetSdk 35, APK Signature Scheme v3).

## Installing on iPhone

1. Open the **Actions** tab → latest **Build iOS App** run → download the **`Swoop-IQ-v0.1.0-ios-unsigned`** artifact and unzip it to get `Swoop-IQ-v0.1.0-ios-unsigned.ipa`.
2. Install on your iPhone using one of:
   - **Sideloadly / AltStore / SideStore** (Windows or macOS, free Apple ID — signs and installs the `.ipa` directly to your iPhone).
   - **Xcode on macOS** — clone this repo, run `cd ios && xcodegen generate`, open `SwoopIQ.xcodeproj`, select your Apple Development Team, and run on your iPhone or archive for TestFlight / App Store.

## Installing on Android (Google Pixel / Android 9+)

1. Open the **Actions** tab → latest **Build Android APK** run → download **`Swoop-IQ-v0.1.0-android-apk`**, unzip, and open `Swoop-IQ-v0.1.0-android.apk` on your phone.
2. Or build locally on Linux/macOS with Android SDK installed:
   ```bash
   bash android/build-apk.sh
   ```

## Repository Layout

- `ios/` — SwiftUI + `WKWebView` iOS 16+ project (`XcodeGen` `project.yml`, `Assets.xcassets` AppIcon, `FlightView.swift`, `ios-bridge.js`, bundled web assets, and `tests/bridge.test.cjs`).
- `android/` — Pure-Java Android `WebView` project (`MainActivity.java`, adaptive launcher icon, edge-to-edge `WindowInsets`, Storage Access Framework import/export, and `PrintManager` printing).

> **Safety notice:** For retrospective post-jump analysis only. GPS errors and sampling affect results; this app does not provide live flight guidance, safe turn altitudes, or certified competition scores.
