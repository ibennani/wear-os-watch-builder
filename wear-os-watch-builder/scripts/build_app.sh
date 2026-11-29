#!/usr/bin/env bash
# Builds a small Wear OS app written in plain Java into a signed APK, without Gradle.
#
#   aapt2 compile -> aapt2 link (+ R.java) -> javac -> d8 (to Android bytecode)
#   -> add classes.dex -> zipalign -> apksigner
#
# Usage:  scripts/build_app.sh <project-folder>
# Result: <project-folder>/build/<package>.apk
. "$(dirname "$0")/common.sh"

proj=$(cd "${1:?Usage: build_app.sh <project-folder>}" && pwd)
need_sdk
pkg=$(manifest_attr "$proj/AndroidManifest.xml" package)
out="$proj/build"; rm -rf "$out"; mkdir -p "$out/gen" "$out/classes" "$out/dex"

say "Compiling resources"
"$BT/aapt2" compile --dir "$proj/res" -o "$out/res.zip"
say "Linking resources and generating R.java"
"$BT/aapt2" link -I "$ANDROID_JAR" --manifest "$proj/AndroidManifest.xml" \
    --java "$out/gen" --auto-add-overlay -o "$out/unsigned.apk" "$out/res.zip"

say "Compiling Java"
find "$proj/src" "$out/gen" -name '*.java' > "$out/sources.txt"
javac -nowarn -encoding UTF-8 --release 11 -classpath "$ANDROID_JAR" -d "$out/classes" @"$out/sources.txt" 2>&1 \
  | grep -v -e '^Note:' || true
[ -n "$(find "$out/classes" -name '*.class' | head -1)" ] || die "javac failed (see errors above)."

say "Converting to Android bytecode (d8)"
min_api=$(grep -oE 'minSdkVersion="[0-9]+"' "$proj/AndroidManifest.xml" | grep -oE '[0-9]+' || echo 30)
mapfile -t classes < <(find "$out/classes" -name '*.class')
"$BT/d8" --release --lib "$ANDROID_JAR" --min-api "$min_api" --output "$out/dex" "${classes[@]}"

python3 - "$out/unsigned.apk" "$out/dex/classes.dex" <<'PY'
import sys, zipfile
with zipfile.ZipFile(sys.argv[1], "a", zipfile.ZIP_DEFLATED) as z:
    z.write(sys.argv[2], "classes.dex")
PY
"$BT/zipalign" -p -f 4 "$out/unsigned.apk" "$out/aligned.apk"
say "Signing"
sign_apk "$out/aligned.apk" "$out/$pkg.apk"
rm -rf "$out/unsigned.apk" "$out/aligned.apk" "$out/res.zip" "$out/classes" "$out/gen" "$out/dex" "$out/sources.txt"
ok "Built $out/$pkg.apk ($(wc -c < "$out/$pkg.apk") bytes)"
