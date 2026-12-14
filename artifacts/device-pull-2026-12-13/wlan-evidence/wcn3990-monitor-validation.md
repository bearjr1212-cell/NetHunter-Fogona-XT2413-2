# Fogona WCN3990 monitor-mode validation

Date: 2026-12-13

## Passed
- Runtime QCACLD mode switch via `/sys/module/wlan/parameters/con_mode`: 0 -> 4.
- Driver log: `Driver mode successfully changed to 4`.
- `/sys/class/net/wlan0/type` = 803 (IEEE 802.11 radiotap).
- `ip link set wlan0 up` succeeded.
- Channel control node exists at `/sys/devices/platform/soc/c800000.qcom,icnss/net/wlan0/monitor_mode_channel`.
- Writing `44 0` set channel 44 at 20 MHz (enum 0); writing `44 20` was rejected as invalid bandwidth.
- `tcpdump` reports link type `IEEE802_11_RADIO` and successfully captured beacon frames and encrypted data frames at 5220 MHz; 6 packets captured, 55 received by filter, 0 dropped by kernel.

## Injection status
- A minimal 44-byte radiotap + wildcard 802.11 probe-request test program compiled and `sendto()` returned success.
- This did not produce a confirmed outgoing frame; the netdev TX counters remained at zero in the counter check. An outgoing-packet capture was inconclusive due a timed-out capture process.
- Therefore injection is **not verified** and no claim of working packet injection is made.

## Current phone state
- `con_mode=4`
- `wlan0` type 803 (radiotap)
- channel 44, 20 MHz
- Android station Wi-Fi is disabled while global monitor mode is active.
- Restore station mode without reboot: write `0` to `/sys/module/wlan/parameters/con_mode`, then run `svc wifi enable`.
