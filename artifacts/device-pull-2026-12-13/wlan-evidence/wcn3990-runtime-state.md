# WCN3990 runtime state

- `con_mode=4` (global monitor mode)
- `wlan0` link type 803: IEEE 802.11 radiotap
- `wlan0` brought UP
- channel set via `/sys/devices/platform/soc/c800000.qcom,icnss/net/wlan0/monitor_mode_channel` to `44 0` (channel 44, 20 MHz enum 0)
- Passive capture succeeded: beacon and encrypted data frames observed at 5220 MHz.
- Android Wi-Fi service is disabled while global monitor mode is active; this is expected.
- Restore station mode without reboot: `echo 0 > /sys/module/wlan/parameters/con_mode` followed by `svc wifi enable`.
- Packet injection remains unverified.
