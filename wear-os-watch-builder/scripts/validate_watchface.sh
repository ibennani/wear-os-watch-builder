#!/usr/bin/env bash
# Checks res/raw/watchface.xml against Google's official Watch Face Format schema.
# Catches typos, wrong element names and wrong attribute types BEFORE you install.
#
# Usage: scripts/validate_watchface.sh <project-folder>
. "$(dirname "$0")/common.sh"

proj=$(cd "${1:?Usage: validate_watchface.sh <project-folder>}" && pwd)
xml="$proj/res/raw/watchface.xml"
[ -f "$xml" ] || die "No $xml"
command -v xmllint >/dev/null 2>&1 || die "'xmllint' is missing (package libxml2-utils on Debian/Ubuntu, libxml2 on macOS)."

# WFF version from the manifest property com.google.wear.watchface.format.version
ver=$(python3 - "$proj/AndroidManifest.xml" <<'PY'
import sys, xml.etree.ElementTree as ET
A = "{http://schemas.android.com/apk/res/android}"
for p in ET.parse(sys.argv[1]).getroot().iter("property"):
    if p.get(A + "name") == "com.google.wear.watchface.format.version":
        print(p.get(A + "value")); break
PY
)
[ -n "$ver" ] || die "Manifest has no com.google.wear.watchface.format.version property."

XSD="$WOB_HOME/wff-xsd"
if [ ! -f "$XSD/$ver/watchface.xsd" ]; then
  say "Downloading the official WFF schemas from github.com/google/watchface"
  tmp=$(mktemp -d)
  if command -v git >/dev/null 2>&1; then
    git clone -q --depth 1 https://github.com/google/watchface "$tmp/wf"
  else
    curl -fsSL https://codeload.github.com/google/watchface/tar.gz/refs/heads/main | tar xz -C "$tmp"
    mv "$tmp"/watchface-main "$tmp/wf"
  fi
  "$SCRIPTS_DIR/patch_wff_xsd.sh" "$tmp/wf/third_party/wff/specification/documents" "$XSD"
  cp "$tmp/wf/LICENSE.txt" "$XSD/LICENSE.txt" 2>/dev/null || true
  rm -rf "$tmp"
fi
[ -f "$XSD/$ver/watchface.xsd" ] || die "No schema for WFF version $ver."

say "Validating watchface.xml against WFF version $ver"
xmllint --noout --schema "$XSD/$ver/watchface.xsd" "$xml"
ok "watchface.xml is valid WFF $ver"
