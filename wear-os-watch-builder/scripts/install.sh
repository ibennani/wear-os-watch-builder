#!/usr/bin/env bash
# Installs a built project on the connected watch and shows it:
#   - watch face: installs it and makes it the active watch face
#   - app:        installs it and opens it
# Then takes a screenshot so you (or Claude) can check the result.
#
# Usage: scripts/install.sh <project-folder>
. "$(dirname "$0")/common.sh"

proj=$(cd "${1:?Usage: install.sh <project-folder>}" && pwd)
pkg=$(manifest_attr "$proj/AndroidManifest.xml" package)
apk="$proj/build/$pkg.apk"
[ -f "$apk" ] || die "No $apk. Build the project first."
kind=$(cat "$proj/.wob-type" 2>/dev/null || echo app)
[ "$("$ADB" devices | awk 'NR>1 && $2=="device"' | wc -l)" -ge 1 ] || die "No watch connected. Run scripts/connect_watch.sh"

say "Installing $pkg"
if ! out=$("$ADB" install -r "$apk" 2>&1); then
  echo "$out" >&2
  if echo "$out" | grep -q 'INSTALL_FAILED_UPDATE_INCOMPATIBLE'; then
    die "A version signed with a different key is installed. Uninstall it first: $ADB uninstall $pkg"
  fi
  die "Install failed."
fi
ok "Installed"

# Wake the screen first; a sleeping watch ignores some commands.
"$ADB" shell input keyevent KEYCODE_WAKEUP >/dev/null 2>&1 || true

if [ "$kind" = "watchface" ]; then
  # Samsung's watch face picker often does not list sideloaded faces.
  # This debug broadcast activates the face directly; afterwards it also
  # appears among the favourites, so you can switch back and forth.
  say "Activating the watch face"
  "$ADB" shell am broadcast -a com.google.android.wearable.app.DEBUG_SURFACE \
      --es operation set-watchface --es watchFaceId "$pkg" >/dev/null
  # Go to the watch face screen, in case a menu (e.g. Settings) is open on top.
  "$ADB" shell input keyevent KEYCODE_HOME >/dev/null 2>&1 || true
else
  say "Opening the app"
  "$ADB" shell am force-stop "$pkg" >/dev/null 2>&1 || true
  sleep 1
  "$ADB" shell am start -W -n "$pkg/.MainActivity" >/dev/null
fi
sleep 3
"$SCRIPTS_DIR/screenshot.sh" "$proj/build/screenshot.png"
