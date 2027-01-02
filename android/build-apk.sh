#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

ANDROID_SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-/opt/android-sdk}}"
BUILD_TOOLS="${ANDROID_BUILD_TOOLS:-$(ls -d "$ANDROID_SDK"/build-tools/* 2>/dev/null | sort -V | tail -n 1)}"
PLATFORM_JAR="${ANDROID_PLATFORM_JAR:-$(ls -d "$ANDROID_SDK"/platforms/android-* 2>/dev/null | sort -V | tail -n 1)/android.jar}"

IOS_WEB_DIR="$REPO_ROOT/ios/SwoopIQ/Web"
SHA_FILE="$REPO_ROOT/ios/recovered-assets.sha256"

APP_DIR="$SCRIPT_DIR/app/src/main"
ASSETS_WEB_DIR="$APP_DIR/assets/web"
BUILD_DIR="$SCRIPT_DIR/build"
DIST_DIR="$SCRIPT_DIR/dist"
KEYSTORE_DIR="$SCRIPT_DIR/keystore"
KEYSTORE_FILE="${ANDROID_KEYSTORE_FILE:-$KEYSTORE_DIR/swoop-iq-release.jks}"
KEY_ALIAS="${ANDROID_KEY_ALIAS:-swoopiq}"
KEY_PASS="${ANDROID_KEY_PASS:-swoopiq-android-key}"
OUT_APK="$DIST_DIR/Swoop-IQ-v0.1.1-android.apk"

mkdir -p "$ASSETS_WEB_DIR" "$BUILD_DIR/res_flat" "$BUILD_DIR/gen" "$BUILD_DIR/classes" "$BUILD_DIR/dex" "$DIST_DIR" "$KEYSTORE_DIR"

echo "Using build-tools: $BUILD_TOOLS"
echo "Using platform:    $PLATFORM_JAR"

# 1. Sync and verify the 10 unmodified recovered web assets (excluding ios-bridge.js)
rm -rf "$ASSETS_WEB_DIR"/*
while read -r expected_hash rel_path; do
  [ -n "${expected_hash:-}" ] || continue
  base="$(basename "$rel_path")"
  cp "$IOS_WEB_DIR/$base" "$ASSETS_WEB_DIR/$base"
  actual_hash="$(sha256sum "$ASSETS_WEB_DIR/$base" | awk '{print $1}')"
  if [ "$actual_hash" != "$expected_hash" ]; then
    echo "ERROR: SHA-256 mismatch for $base" >&2
    exit 1
  fi
done < "$SHA_FILE"
echo "Synced and verified 10 recovered web assets."

# 2. Compile Android resources with aapt2
rm -rf "$BUILD_DIR/res_flat"/* "$BUILD_DIR/gen"/* "$BUILD_DIR/classes"/* "$BUILD_DIR/dex"/*
"$BUILD_TOOLS/aapt2" compile --dir "$APP_DIR/res" -o "$BUILD_DIR/res_flat/resources.zip"

# 3. Link resources, manifest, and assets into unsigned base APK
"$BUILD_TOOLS/aapt2" link \
  -o "$BUILD_DIR/app-unsigned.apk" \
  -I "$PLATFORM_JAR" \
  --manifest "$APP_DIR/AndroidManifest.xml" \
  -A "$APP_DIR/assets" \
  --java "$BUILD_DIR/gen" \
  --auto-add-overlay \
  "$BUILD_DIR/res_flat/resources.zip"

# 4. Compile Java sources
find "$BUILD_DIR/gen" "$APP_DIR/java" -name '*.java' > "$BUILD_DIR/sources.list"
javac --release 11 \
  -classpath "$PLATFORM_JAR" \
  -d "$BUILD_DIR/classes" \
  @"$BUILD_DIR/sources.list"

# 5. Convert bytecode to DEX (min-api 28)
CLASS_FILES=()
while IFS= read -r -d '' f; do
  CLASS_FILES+=("$f")
done < <(find "$BUILD_DIR/classes" -name '*.class' -print0)

"$BUILD_TOOLS/d8" \
  --release \
  --min-api 28 \
  --lib "$PLATFORM_JAR" \
  --output "$BUILD_DIR/dex" \
  "${CLASS_FILES[@]}"

# 6. Inject classes.dex into APK
cp "$BUILD_DIR/app-unsigned.apk" "$BUILD_DIR/app-with-dex.apk"
(cd "$BUILD_DIR/dex" && zip -q -u "$BUILD_DIR/app-with-dex.apk" classes.dex)

# 7. Zipalign (4-byte alignment)
"$BUILD_TOOLS/zipalign" -f -p 4 "$BUILD_DIR/app-with-dex.apk" "$BUILD_DIR/app-aligned.apk"

# 8. Generate signing keystore if absent
if [ ! -f "$KEYSTORE_FILE" ]; then
  keytool -genkeypair -noprompt \
    -keystore "$KEYSTORE_FILE" \
    -storepass "$KEY_PASS" \
    -keypass "$KEY_PASS" \
    -alias "$KEY_ALIAS" \
    -keyalg RSA \
    -keysize 2048 \
    -validity 10000 \
    -dname "CN=Swoop IQ, O=Utkarsh Dagor, L=US, C=US"
fi

# 9. Sign APK with v2 & v3 schemes
"$BUILD_TOOLS/apksigner" sign \
  --ks "$KEYSTORE_FILE" \
  --ks-key-alias "$KEY_ALIAS" \
  --ks-pass "pass:$KEY_PASS" \
  --key-pass "pass:$KEY_PASS" \
  --v1-signing-enabled true \
  --v2-signing-enabled true \
  --v3-signing-enabled true \
  --out "$OUT_APK" \
  "$BUILD_DIR/app-aligned.apk"

# 10. Verify alignment and signature
"$BUILD_TOOLS/zipalign" -c -p 4 "$OUT_APK"
"$BUILD_TOOLS/apksigner" verify --verbose --print-certs "$OUT_APK"
ls -lh "$OUT_APK"
