#!/usr/bin/env bash
# Google publishes the Watch Face Format (WFF) as XSD schema files, but they use a
# few constructs that the common validator `xmllint` (XSD 1.0) refuses to load.
# This script makes a patched copy that xmllint accepts. Three small changes:
#
#   1. <xs:all> with maxOccurs="unbounded" children is XSD 1.1 only.
#      -> replaced by <xs:choice minOccurs="0" maxOccurs="unbounded">
#         (slightly looser: element order and "required" children are not checked)
#   2. hsbFilterElement.xsd includes itself.          -> self-include removed
#   3. Regex patterns use \: and \_ escapes.          -> plain : and _
#
# Everything else (attribute types, allowed elements, integer x/y, ...) is still
# checked, which catches most real mistakes.
#
# Usage: scripts/patch_wff_xsd.sh <path to .../specification/documents> <output dir>
. "$(dirname "$0")/common.sh"

src=$1; out=$2
[ -f "$src/1/watchface.xsd" ] || die "Not a WFF documents folder: $src"
rm -rf "$out" && mkdir -p "$out" && cp -r "$src"/. "$out"/
find "$out" -name '*.xsd' -exec sed -i.bak \
  -e 's#<xs:all>#<xs:choice minOccurs="0" maxOccurs="unbounded">#' \
  -e 's#</xs:all>#</xs:choice>#' {} +
while IFS= read -r f; do
  b=$(basename "$f")
  sed -i.bak "/<xs:include schemaLocation=\"$b\" *\/>/d" "$f"
done < <(find "$out" -name '*.xsd')
find "$out" -name '*.xsd' -exec sed -i.bak -e '/xs:pattern/{s#\\:#:#g;s#\\_#_#g;}' {} +
find "$out" -name '*.bak' -delete
ok "Patched WFF schemas written to $out"
