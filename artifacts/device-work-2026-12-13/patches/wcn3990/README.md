# Fogona WCN3990 NetHunter patch set

Target: Motorola moto g play (2024), Fogona XT2413-2, Android 14, Qualcomm SM6225 / WCN3990 / QCACLD 3.0.

## Patch stack

- `0001-fogona-enable-pkt-capture-v1.patch` — candidate config-only patch enabling packet-capture v1 in `blair_gki_wlan_defconfig`. Dry-run passes against the available Motorola QCACLD reference tree. It is not a raw injection implementation and has not been applied to the live driver.
- `references/enable_monitor_mode.community.patch` — redundant on the available reference branch because monitor-mode support is already enabled.
- `INJECTION-ROADMAP.md` — source findings, safety restrictions, and gates for implementing actual injection.
- `INJECTION-RESEARCH-2026-12-13-r3.md` — latest device/source investigation report.

## Runtime status

Monitor-mode RX was previously verified with radiotap capture of beacons and encrypted data frames on channel 44. Latest status recheck found `wlan0` DOWN while `con_mode=4` remains configured. No interface state was changed during that recheck.

Injection is NOT verified. A raw probe request's `sendto()` returned success, but TX counters did not increase and independent RF reception was not demonstrated.

## Critical implementation warning

The available Motorola QCACLD reference source intentionally omits `.ndo_start_xmit` from monitor-mode netdev operations and warns that TX in global monitor mode can cause a firmware target assertion. Do not add the normal station TX callback to monitor ops. The cfg80211 management-TX API is not proof of arbitrary raw data-frame injection. Packet-capture v1 is capture/telemetry support, not injection.

The installed module's source revision is not yet matched. The exact `-1-14` kernel source mapping is unconfirmed; the public `-1-21` source is a neighboring reference only. No raw injection code patch is included until the firmware command path and WMI capabilities are established.

## Safety

No live WLAN module or firmware has been replaced. No partitions have been flashed and no reboot performed. Any live driver replacement or partition flashing requires explicit approval.
