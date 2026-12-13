#!/system/bin/sh
set -eu
PARAM=/sys/module/wlan/parameters/con_mode
CHAN=/sys/devices/platform/soc/c800000.qcom,icnss/net/wlan0/monitor_mode_channel
[ -w "$PARAM" ] || { echo "wlan con_mode parameter unavailable" >&2; exit 1; }
mode=$(cat "$PARAM")
[ "$mode" = 4 ] || echo 4 > "$PARAM"
if [ "${1:-}" ]; then
  i=0
  while [ ! -w "$CHAN" ] && [ "$i" -lt 10 ]; do sleep 1; i=$((i+1)); done
  [ -w "$CHAN" ] || { echo "monitor channel control did not appear" >&2; exit 2; }
  # QCACLD sysfs format: channel-number, PHY width enum; 0 = 20 MHz.
  echo "$1 0" > "$CHAN"
fi
/system/bin/ip link set wlan0 up
cat "$PARAM"
/system/bin/ip -details link show wlan0
