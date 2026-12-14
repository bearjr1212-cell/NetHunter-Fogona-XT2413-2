# WCN3990 packet-injection patch roadmap (not yet applied)

## Confirmed runtime

- `con_mode=4` successfully transitions the currently loaded QCACLD driver into global monitor mode.
- `wlan0` becomes ARPHRD 803 / IEEE 802.11 radiotap.
- The driver's `monitor_mode_channel` sysfs node accepts `channel width_enum`; `44 0` selected channel 44 at 20 MHz.
- `tcpdump` captured beacon frames and encrypted data frames on 5220 MHz (channel 44).
- A one-shot broadcast wildcard probe request was accepted by `sendto()`, but no outgoing frame was observed in the attempted TX tap and netdev TX counters remained zero. This is **not proof of packet injection**.

## Source review findings

Reference source branch: `android-14-release-u1tf34.100-35-5-3-1` from Motorola's public QCACLD-3.0 repository; archive SHA-256 is recorded in `motorola-qcacld-u1tf/`.

The reference `blair_gki_wlan_defconfig` already enables:
- `CONFIG_ICNSS2_MODULE=y`
- `CONFIG_ICNSS2_HELIUM=y`
- `CONFIG_WLAN_SYSFS_MONITOR_MODE_CHANNEL=y`
- `CONFIG_FEATURE_MONITOR_MODE_SUPPORT=y`

The reference Kbuild includes `wlan_hdd_rx_monitor.o` and HTT monitor RX when `FEATURE_MONITOR_MODE_SUPPORT` is enabled. `CONFIG_WLAN_FEATURE_PKT_CAPTURE` is only enabled by the stock default config for specific platforms (SDM660 / QCA6490); it is not enabled in the Blair GKI defconfig. Patch 0001 enables packet-capture v1 only. Packet-capture v2 is intentionally not enabled because the source config ties it to newer QCA6490 targets.

The reference source also contains a warning in `ol_txrx.c`: `No Tx in monitor mode, otherwise results in target assert.` The regular HDD transmit path calls `hdd_get_transmit_mac_addr()` and drops packets when no permitted transmit MAC is returned. This is a strong indication that simply removing one check or forcing firmware service bits is unsafe and insufficient.

The currently loaded vendor module contains `WMI_PDEV_FRAME_INJECT_CMDID` and management-frame TX symbols, but the reference QCACLD source branch does not expose a matching simple raw-TX implementation. The reference branch is not yet proven identical to the device's binary/source revision.

## Required implementation work

1. Obtain the exact QCACLD, host-common, fw-api, and platform sources used to build this phone's loaded `wlan` module.
2. Match `Module.symvers`, kernel KMI, and module CRCs to the running kernel before compiling a replacement.
3. Trace the existing `WMI_PDEV_FRAME_INJECT_CMDID` implementation and firmware service-ready capability checks in the exact source revision.
4. Implement a separate monitor-netdev TX path that validates radiotap, accepts only well-formed 802.11 management frames initially, strips radiotap safely, and routes frames through the supported WMI management-TX API.
5. Do not spoof all firmware service bits, change raw-TX header macros globally, or bypass firmware capability checks. These can trigger firmware asserts or corrupt frame parsing.
6. Add per-frame validation, bounded rate limiting, TX completion/error accounting, and a runtime disable switch.
7. Build and validate the module offline; compare imported/exported symbols and CRCs. Keep the stock vendor module and board calibration firmware for rollback.

## Implementation status

A WCN3990 raw 802.11 TX adapter has been implemented under
`artifacts/device-work-2026-12-13/wcn3990-research/motorola-qcacld-u1tf/tree/core/dp/txrx/`
(`ol_tx_raw.h`, `ol_tx_raw.c`) with a debugfs entry in `core/hdd/src/wlan_hdd_rx_monitor.c`
and build/config wiring in `Kbuild` and `configs/blair_gki_wlan_defconfig`.

Key design decisions (from roadmap safety constraints):
- Route raw frames through a valid non-monitor vdev (wlan0 default), NOT the
  monitor netdev. QCACLD source warns "No Tx in monitor mode, otherwise results
  in target assert." `wlan_hdd_rx_monitor.c` does NOT attach `.ndo_start_xmit`
  to the monitor netdev.
- Use the legacy OL datapath `ol_tx_non_std_ll()` with `htt_pkt_type_raw`,
  not DP 3.0 `dp_tx_non_std()`.
- Safety controls: runtime enable/disable switch, fixed-window rate limiting
  (50 frames/sec), 802.11 frame validation, WDS/4-address rejection, TX
  completion/error accounting via stats.
- Raw TX is disabled by default; must be explicitly enabled at runtime.

This is reference code against the QCACLD U1TF source tree. It has NOT been
built or installed against the live device. Exact CLD/CMN/FW-API revision
matching is still required before deployment.

## Current decision

Monitor mode and RX are proven. Raw TX implementation exists as reference code
but remains unvalidated. No unsafe injection bypass patch has been applied.
The one-shot probe test source is retained under `tests/` for later regression
testing once a valid TX path exists.
