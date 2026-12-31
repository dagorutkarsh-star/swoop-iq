# Audit and parity plan

## Source and architecture

Recovered source: APK v22, ten packaged HTML/JavaScript files. No original Android Gradle project, signing material, repository, or automated tests were supplied. Web code uses browser globals with script order dependencies rather than a package/build system. There is no discovered login, backend database, analytics SDK, or live sensor integration. GPS parsing, event detection, rendering, flight data, and notes run locally; persistence uses localStorage.

Selected approach: SwiftUI shell with WKWebView preserves the exact current analysis algorithms and sample data, and avoids rewriting event detection before reference tests exist. Tradeoff: the flight UI remains web based; native accessibility, web storage behavior, online map/weather access from bundled content, and app-review suitability require device validation. Native modules are isolated in FlightView.swift; the compatibility bridge is ios-bridge.js. A full SwiftUI rewrite can follow after golden-track regression fixtures are established.

## Feature parity

| Current workflow | iOS implementation | Verification status |
| --- | --- | --- |
| Sample flight log and filters | Original bundled JS and sample data | Assets unchanged; device pending |
| CSV/FlySight, GPX, JSON import | Native Files picker to original importFiles | Bridge byte roundtrip passed; parser/device pending |
| Canopy isolation and landing events | Original canopy.js and landing.js | Hash match; numerical regression pending |
| Timeline, charts, units, comparison | Original app.js and telemetry.js | Hash match; touch/accessibility pending |
| 3D bird view and ground reference | Original bird.js, ground.js, bird-tab.js | Hash match; device graphics pending |
| Map imagery | Existing OSM and Esri HTTPS tile requests | Network/offline device tests pending |
| Historical wind | Existing Open-Meteo requests/cache | Network/offline device tests pending |
| Notes and session persistence | Persistent WKWebsiteDataStore/localStorage | Relaunch/update tests pending |
| Session/report export | Native share sheet | Bridge messages passed; share sheet pending |
| Print report | Native UIPrintInteractionController | Bridge message passed; AirPrint pending |
| Delete confirmation | Native WKUIDelegate alert | Device pending |
| External attribution links | Open in system browser | Device pending |
| Live Bluetooth altimeter acquisition | Absent from supplied implementation | Future feature; no parity claimed |

## Data and external services

Map tiles disclose the viewed area to OpenStreetMap or Esri. Historical weather sends landing coordinates and date to Open-Meteo. The recovered UI describes these disclosures; audit timing of requests and consent before release. No credentials or transport exceptions were added. The initial privacy manifest declares no tracking or collected data; this is a development placeholder that requires review against actual service behavior and App Store definitions. Do not submit it as an audited privacy declaration.

## Phases and acceptance

1. Completed here: recover source, retain hashes, document parity, add native shell/import/export/printing, test bridge and syntax.
2. Next: generate and compile Xcode project on macOS; fix compile/runtime findings. Acceptance: launch and import a supplied FlySight CSV on a real iPhone.
3. Regression: compare identical exported tracks and event results on Android and iPhone, persist/relaunch, backup/restore. Acceptance: matching event statuses/times and no data loss.
4. Usability: accessibility, dark/light, supported screen sizes, offline/error states, memory/performance on long tracks. Acceptance: documented device matrix passes.
5. Release: final icon, permissions/privacy/licensing review, signed archive, TestFlight, store metadata. Acceptance: reviewed retrospective-analysis behavior and device test results; no jump guidance or safety guarantees.

Do not interpret recovery estimates, wind models, or GPS metrics as safe turn altitudes or live flight guidance. Existing confidence and uncertainty labels are preserved. Recovery logic has not changed in this migration.
