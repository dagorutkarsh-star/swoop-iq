# Swoop IQ iOS • first development build

This project reuses the flight lab recovered from Swoop-IQ-Android.apk version 22. The ten original web assets are unchanged. SwiftUI hosts a persistent WKWebView; native Files import, share-sheet JSON/CSV export, printing, and deletion confirmation adapt Android-only behavior for iOS.

## Build on macOS

1. Install Xcode and its iOS simulator; install XcodeGen (`brew install xcodegen`).
2. In this folder run `xcodegen generate`.
3. Open `SwoopIQ.xcodeproj`, select the SwoopIQ target, choose your Apple development team, and change the bundle identifier if needed.
4. Select an installed iPhone simulator and run. For a device, enable Developer Mode, connect the iPhone, select it, and run with signing configured.
5. Build from the command line with `xcodebuild -project SwoopIQ.xcodeproj -scheme SwoopIQ -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build`.

XcodeGen generates Info.plist from project.yml. This archive is source, not an IPA or a signed installable app. Windows cannot compile this project locally; use a Mac or an authorized macOS CI service. No build was performed in Xcode.

## What works in the implementation

- Bundled sample flights, canopy-only analysis, automatic event detection, linked charts, 3D replay, notes and comparison use the existing JavaScript.
- Native Import GPS accepts files from Files, including CSV, GPX, and exported JSON. Limit: 25 MB per file. The original in-page import remains available but needs device verification.
- Session and report exports open the system share sheet. Report printing uses the system print interface.
- Persistent WKWebView storage keeps imports and notes on this installation. Android/browser storage does not migrate automatically: export a session from the old app and import it here.

## Verification and remaining work

Run `node tests/bridge.test.cjs`. JavaScript syntax and recovered-asset hashes were also checked. These checks do not establish iOS runtime correctness.

Before TestFlight: compile in Xcode; verify CSV/GPX import, malformed-file handling, session export/reimport, persistence after relaunch, deletion confirmation, AirPrint, portrait/landscape and iPad presentation, touch/pinch charts, offline maps/weather, VoiceOver and Dynamic Type. Compare event outputs against the Android version using identical tracks. Add the final icon and launch assets, review third-party licensing and attribution, privacy declarations and external network behavior, then configure signing and TestFlight. App Store readiness has not been established.

No Bluetooth acquisition exists in the recovered web assets. This build imports recorded tracks only. No location, Bluetooth, health, or motion permissions are requested.
