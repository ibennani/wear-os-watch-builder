#!/usr/bin/env bash
# Accessibility check for a watch face or app project (no watch needed).
# Lists what may stop people who use the TalkBack screen reader, large text or who
# cannot tell colors apart, sorted as MUST FIX / SHOULD CHECK / GOOD TO KNOW.
# Explained in references/accessibility.md.
#
# Usage: scripts/check_accessibility.sh <project-folder> [--screen-px 480] [--dpi 320] [--strict]
# Tip:   get the real values from the watch with  adb shell wm size  and  adb shell wm density
. "$(dirname "$0")/common.sh"

[ -n "${1:-}" ] || die "Usage: check_accessibility.sh <project-folder> [--screen-px N] [--dpi N] [--strict]"
command -v python3 >/dev/null 2>&1 || die "python3 is needed."
python3 "$SCRIPTS_DIR/a11y_check.py" "$@"
