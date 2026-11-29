#!/usr/bin/env bash
# Builds a Watch Face Format (WFF) watch face into a signed APK.
# A WFF watch face contains NO code, only XML and images, so the build is short:
#
#   validate XML -> aapt2 compile -> aapt2 link -> zipalign -> apksigner
#
# Usage:  scripts/build_watchface.sh <project-folder> [--no-validate]
# Result: <project-folder>/build/<package>.apk
. "$(dirname "$0")/common.sh"

proj=$(cd "${1:?Usage: build_watchface.sh <project-folder>}" && pwd)
need_sdk
[ "${2:-}" = "--no-validate" ] || "$SCRIPTS_DIR/validate_watchface.sh" "$proj"

pkg=$(manifest_attr "$proj/AndroidManifest.xml" package)
out="$proj/build"; rm -rf "$out"; mkdir -p "$out"

say "Compiling resources"
"$BT/aapt2" compile --dir "$proj/res" -o "$out/res.zip"
say "Linking APK"
"$BT/aapt2" link -I "$ANDROID_JAR" --manifest "$proj/AndroidManifest.xml" \
    -o "$out/unsigned.apk" "$out/res.zip"
"$BT/zipalign" -p -f 4 "$out/unsigned.apk" "$out/aligned.apk"
say "Signing"
sign_apk "$out/aligned.apk" "$out/$pkg.apk"
rm -f "$out/unsigned.apk" "$out/aligned.apk" "$out/res.zip"
ok "Built $out/$pkg.apk ($(wc -c < "$out/$pkg.apk") bytes)"
