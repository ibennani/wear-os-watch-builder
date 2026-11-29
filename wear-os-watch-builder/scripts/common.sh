#!/usr/bin/env bash
# Shared settings for all scripts. Source it: . "$(dirname "$0")/common.sh"
#
# Everything the skill downloads or creates lives in one folder, so it is easy
# to find and easy to delete:   $WOB_HOME  (default: ~/.wear-os-builder)
#
#   $WOB_HOME/sdk/          Android SDK (build-tools, platform, platform-tools)
#   $WOB_HOME/keystore/     your private signing key  <-- never share or commit
#   $WOB_HOME/wff-xsd/      Watch Face Format schemas, patched for xmllint

set -euo pipefail

WOB_HOME="${WOB_HOME:-$HOME/.wear-os-builder}"
SDK="${ANDROID_SDK_ROOT:-$WOB_HOME/sdk}"
BUILD_TOOLS_VERSION="${BUILD_TOOLS_VERSION:-36.0.0}"
PLATFORM_VERSION="${PLATFORM_VERSION:-36}"

BT="$SDK/build-tools/$BUILD_TOOLS_VERSION"
ANDROID_JAR="$SDK/platforms/android-$PLATFORM_VERSION/android.jar"
ADB="${ADB:-$SDK/platform-tools/adb}"
if [ ! -x "$ADB" ] && command -v adb >/dev/null 2>&1; then ADB="$(command -v adb)"; fi

KEYSTORE_DIR="$WOB_HOME/keystore"
KEYSTORE="$KEYSTORE_DIR/release.jks"
KEY_ALIAS="wearbuilder"

SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC2034  # used by scripts that source this file
SKILL_DIR="$(cd "$SCRIPTS_DIR/.." && pwd)"

say()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m OK\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31mERROR:\033[0m %s\n' "$*" >&2; exit 1; }

need_sdk() {
  [ -x "$BT/aapt2" ] && [ -f "$ANDROID_JAR" ] || die "Android SDK not found in $SDK. Run scripts/setup_sdk.sh first."
}

need_keystore() {
  [ -f "$KEYSTORE" ] || "$SCRIPTS_DIR/make_keystore.sh"
}

# Sign an aligned APK with the local key and verify it.
sign_apk() {  # sign_apk <in-aligned.apk> <out.apk>
  need_keystore
  local pw; pw="$(cat "$KEYSTORE_DIR/password.txt")"
  "$BT/apksigner" sign --ks "$KEYSTORE" --ks-key-alias "$KEY_ALIAS" \
      --ks-pass "pass:$pw" --key-pass "pass:$pw" --out "$2" "$1"
  "$BT/apksigner" verify "$2"
}

# Read an attribute from AndroidManifest.xml, e.g. manifest_attr file package
manifest_attr() {
  python3 - "$1" "$2" <<'PY'
import sys, xml.etree.ElementTree as ET
A = "{http://schemas.android.com/apk/res/android}"
root = ET.parse(sys.argv[1]).getroot()
name = sys.argv[2]
print(root.get(name) or root.get(A + name) or "")
PY
}
