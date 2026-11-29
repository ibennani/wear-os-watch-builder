#!/usr/bin/env bash
# Saves a screenshot of the watch screen.
# Usage: scripts/screenshot.sh [out.png]     (default: ./watch-screenshot.png)
. "$(dirname "$0")/common.sh"
out=${1:-watch-screenshot.png}
"$ADB" exec-out screencap -p > "$out"
[ -s "$out" ] || die "Screenshot failed (is the watch connected and awake?)"
ok "Screenshot saved: $out"
