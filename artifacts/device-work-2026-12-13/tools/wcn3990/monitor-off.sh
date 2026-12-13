#!/system/bin/sh
set -eu
PARAM=/sys/module/wlan/parameters/con_mode
[ -w "$PARAM" ] || { echo "wlan con_mode parameter unavailable" >&2; exit 1; }
echo 0 > "$PARAM"
/system/bin/ip link set wlan0 down 2>/dev/null || true
if command -v svc >/dev/null 2>&1; then svc wifi enable; fi
cat "$PARAM"
