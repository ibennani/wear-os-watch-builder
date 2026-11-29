#!/usr/bin/env bash
# Creates YOUR OWN signing key (once). Android only installs signed APKs, and an
# update must be signed with the same key as the version already installed.
#
# The key and its random password are stored in $WOB_HOME/keystore/.
# Keep that folder private: never commit it, never share it.
. "$(dirname "$0")/common.sh"

if [ -f "$KEYSTORE" ]; then ok "Signing key already exists: $KEYSTORE"; exit 0; fi
command -v keytool >/dev/null 2>&1 || die "'keytool' is missing (it comes with Java)."

mkdir -p "$KEYSTORE_DIR" && chmod 700 "$KEYSTORE_DIR"
pw=$(python3 -c 'import secrets; print(secrets.token_urlsafe(24))')
( umask 077; printf '%s' "$pw" > "$KEYSTORE_DIR/password.txt" )

keytool -genkeypair -keystore "$KEYSTORE" -storetype PKCS12 -alias "$KEY_ALIAS" \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -storepass "$pw" -keypass "$pw" \
  -dname "CN=Wear OS Watch Builder (local key)" >/dev/null 2>&1
chmod 600 "$KEYSTORE"
ok "Created your private signing key in $KEYSTORE_DIR (keep it safe, do not share it)"
