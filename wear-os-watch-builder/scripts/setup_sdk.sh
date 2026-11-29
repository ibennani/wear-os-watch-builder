#!/usr/bin/env bash
# Downloads the small part of the Android SDK that the skill needs.
# No Android Studio, no Gradle. About 500 MB on disk.
#
# Usage:  scripts/setup_sdk.sh
# Needs:  bash, curl, unzip, python3, Java 17 or newer (java + javac)
. "$(dirname "$0")/common.sh"

for c in curl unzip python3 java javac; do
  command -v "$c" >/dev/null 2>&1 || die "'$c' is missing. Install it first (see README: Requirements)."
done
jv=$(javac -version 2>&1 | grep -oE '[0-9]+' | head -1)
[ "${jv:-0}" -ge 17 ] || die "Java 17 or newer is needed (found javac $jv)."

case "$(uname -s)" in
  Linux)  HOST=linux ;;
  Darwin) HOST=macosx ;;
  *) die "Unsupported OS $(uname -s). On Windows, run the skill inside WSL (Ubuntu)." ;;
esac

if [ -x "$BT/aapt2" ] && [ -f "$ANDROID_JAR" ] && [ -x "$SDK/platform-tools/adb" ]; then
  ok "Android SDK already installed in $SDK"; exit 0
fi

mkdir -p "$SDK"
REPO=https://dl.google.com/android/repository
say "Looking up the latest Android command-line tools"
url=$(curl -fsSL "$REPO/repository2-3.xml" | python3 -c '
import sys, platform, xml.etree.ElementTree as ET
host = sys.argv[1]
arm = platform.machine().lower() in ("arm64", "aarch64")
root = ET.fromstring(sys.stdin.read())
best = None
for p in root.iter():
    if p.tag.endswith("remotePackage") and p.get("path") == "cmdline-tools;latest":
        for a in p.iter():
            if not a.tag.endswith("archive"): continue
            os_ = [x.text for x in a.iter() if x.tag.endswith("host-os")]
            u = [x.text for x in a.iter() if x.tag.endswith("url")]
            if os_ and os_[0] == host and u:
                if best is None or (arm and "arm64" in u[0]): best = u[0]
print(best or "")' "$HOST")
[ -n "$url" ] || die "Could not find the command-line tools download."

tmp=$(mktemp -d)
say "Downloading $url"
curl -fL --progress-bar "$REPO/$url" -o "$tmp/cmdline-tools.zip"
unzip -q "$tmp/cmdline-tools.zip" -d "$tmp"
rm -rf "$SDK/cmdline-tools/latest" && mkdir -p "$SDK/cmdline-tools"
mv "$tmp/cmdline-tools" "$SDK/cmdline-tools/latest"
rm -rf "$tmp"

SDKMANAGER="$SDK/cmdline-tools/latest/bin/sdkmanager"
say "Accepting the Android SDK licenses (read them at https://developer.android.com/studio/terms)"
yes | "$SDKMANAGER" --sdk_root="$SDK" --licenses >/dev/null || true
say "Installing build-tools $BUILD_TOOLS_VERSION, platform android-$PLATFORM_VERSION and platform-tools (adb)"
"$SDKMANAGER" --sdk_root="$SDK" "build-tools;$BUILD_TOOLS_VERSION" "platforms;android-$PLATFORM_VERSION" "platform-tools" >/dev/null

[ -x "$BT/aapt2" ] && [ -f "$ANDROID_JAR" ] || die "Install finished but files are missing in $SDK"
ok "Android SDK ready in $SDK"
