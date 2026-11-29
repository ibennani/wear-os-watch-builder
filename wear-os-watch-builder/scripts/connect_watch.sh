#!/usr/bin/env bash
# Connects adb to the watch over Wi-Fi ("Wireless debugging").
#
# The watch shows TWO DIFFERENT PORTS (same IP address). Do not mix them up:
#
#   CONNECTION port  main "Wireless debugging" screen, "IP address & port"
#                    e.g. 192.168.1.50:41234   -> used EVERY time to connect
#   PAIRING port     "Pair new device" screen, next to the 6-digit code
#                    e.g. 192.168.1.50:37099   -> used ONCE, together with the code
#
# Usage:
#   scripts/connect_watch.sh pair 192.168.1.50:37099 123456   # once: PAIRING ip:port + code
#   scripts/connect_watch.sh                                   # find the watch automatically
#   scripts/connect_watch.sh 192.168.1.50:41234                # CONNECTION ip:port by hand
#   scripts/connect_watch.sh 192.168.1.50                      # find it, only at this IP
#
# Step-by-step guide with pictures: references/watch-connection.md
. "$(dirname "$0")/common.sh"
[ -x "$ADB" ] || die "adb not found. Run scripts/setup_sdk.sh first."

if [ "${1:-}" = "pair" ]; then
  [ $# -eq 3 ] || die "Usage: connect_watch.sh pair <PAIRING ip:port> <6-digit code>  (both from the 'Pair new device' screen)"
  [[ "$2" =~ ^[0-9.]+:[0-9]+$ ]] || die "'$2' should look like 192.168.1.50:37099 (IP:PAIRING port from the 'Pair new device' screen)."
  [[ "$3" =~ ^[0-9]{6}$ ]] || die "'$3' should be the 6-digit pairing code."
  say "Pairing with $2 (pairing port) using code $3"
  if ! "$ADB" pair "$2" "$3"; then
    die "Pairing failed. Use the port shown on the 'Pair new device' screen (NOT the one on the main Wireless debugging screen), and run the command while that screen is still open - the code expires quickly."
  fi
  ok "Paired. Now connect with: scripts/connect_watch.sh   (or with the CONNECTION ip:port from the main Wireless debugging screen)"
  exit 0
fi

# A full ip:port = connect directly with the CONNECTION port.
if [[ "${1:-}" =~ ^[0-9.]+:[0-9]+$ ]]; then
  say "Connecting to $1 (connection port)"
  if "$ADB" connect "$1" 2>&1 | tee /dev/stderr | grep -q 'connected to'; then
    ok "Connected to $1"; exit 0
  fi
  die "Could not connect to $1. Use the port on the MAIN Wireless debugging screen (not the pairing port). If this computer was never paired, pair first: scripts/connect_watch.sh pair <PAIRING ip:port> <code>"
fi

ip_filter=${1:-}
already=$("$ADB" devices | awk 'NR>1 && $2=="device"{print $1}' | grep -E "${ip_filter:-.}" || true)
if [ -n "$already" ]; then ok "Already connected: $already"; exit 0; fi

say "Looking for the watch on the network (mDNS)"
"$ADB" start-server >/dev/null 2>&1 || true
sleep 2
cands=$("$ADB" mdns services 2>/dev/null | grep '_adb-tls-connect' | grep -oE '[0-9]+(\.[0-9]+){3}:[0-9]+' | grep -E "^${ip_filter:-.}" || true)

for c in $cands; do
  if "$ADB" connect "$c" 2>&1 | grep -q '^connected\|already connected'; then
    ok "Connected to $c"; "$ADB" -s "$c" shell getprop ro.product.model 2>/dev/null | sed 's/^/    model: /'; exit 0
  fi
done

cat >&2 <<EOF
Could not connect automatically. Check that:
  - the watch and this computer are on the same Wi-Fi network
  - Wireless debugging is ON on the watch (it turns itself off after a while)
  - the computer is paired (once): scripts/connect_watch.sh pair <PAIRING ip:port> <code>
Or connect by hand with the CONNECTION address from the main Wireless debugging screen:
  scripts/connect_watch.sh 192.168.1.50:41234
EOF
exit 1
