#!/usr/bin/env bash
# Starts a new project from a template.
#
# Usage:
#   scripts/new_project.sh watchface <folder> "<Display name>" <package.name>
#   scripts/new_project.sh app       <folder> "<Display name>" <package.name>
#
# Example:
#   scripts/new_project.sh watchface ~/watch/bigclock "Big Clock" com.example.bigclock
. "$(dirname "$0")/common.sh"

[ $# -eq 4 ] || die 'Usage: new_project.sh <watchface|app> <folder> "<Display name>" <package.name>'
kind=$1; dest=$2; name=$3; pkg=$4

case "$kind" in
  watchface) tpl="$SKILL_DIR/templates/watchface-digital" ;;
  app)       tpl="$SKILL_DIR/templates/app-location" ;;
  *) die "First argument must be 'watchface' or 'app'." ;;
esac
[[ "$pkg" =~ ^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$ ]] || die "Package name must look like com.example.myname (lowercase, at least one dot)."
[ ! -e "$dest" ] || die "$dest already exists. Pick a new folder."

mkdir -p "$(dirname "$dest")"
cp -r "$tpl" "$dest"
# Escape characters that are special in sed replacement and XML.
esc_name=$(printf '%s' "$name" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e "s/'/\\\\'/g" -e 's/[\/&]/\\&/g')
find "$dest" -type f \( -name '*.xml' -o -name '*.java' \) -print0 |
  xargs -0 sed -i.bak -e "s/__APP_NAME__/$esc_name/g" -e "s/__PACKAGE__/$pkg/g"
find "$dest" -name '*.bak' -delete
echo "$kind" > "$dest/.wob-type"
ok "Created $kind project '$name' ($pkg) in $dest"
