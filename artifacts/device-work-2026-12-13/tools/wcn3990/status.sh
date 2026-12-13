#!/system/bin/sh
PARAM=/sys/module/wlan/parameters/con_mode
CHAN=/sys/devices/platform/soc/c800000.qcom,icnss/net/wlan0/monitor_mode_channel
[ -r "$PARAM" ] && echo "con_mode=$(cat "$PARAM")" || echo "con_mode unavailable"
[ -r /sys/class/net/wlan0/type ] && echo "wlan0_type=$(cat /sys/class/net/wlan0/type)"
[ -r /sys/class/net/wlan0/operstate ] && echo "wlan0_operstate=$(cat /sys/class/net/wlan0/operstate)"
[ -e "$CHAN" ] && echo "monitor_channel_control=present" || echo "monitor_channel_control=absent"
