# Fogona WCN3990 NetHunter patch set

Target: Motorola moto g play (2024), Fogona XT2413-2, Android 14, Qualcomm QCACLD 3.0 / WCN3990.

## Patch stack

- `0001-fogona-enable-pkt-capture-v1.patch` — new candidate patch for the Motorola `blair_gki_wlan_defconfig`; enables packet-capture v1 only. `patch --dry-run` passed against the downloaded Motorola QCACLD reference branch. Not applied to the live driver.
- `references/enable_monitor_mode.community.patch` — upstream/community one-line defconfig patch. Redundant on the downloaded reference branch because `CONFIG_FEATURE_MONITOR_MODE_SUPPORT := y` is already present in its `default_defconfig`.
- `INJECTION-ROADMAP.md` — exact findings and safe implementation plan for raw management-frame injection. No speculative firmware bypasses included.

## Runtime

Monitor mode is currently enabled on the phone with `con_mode=4`, `wlan0` up, and channel 44 / 20 MHz. Use `../tools/wcn3990/status.sh`, `monitor-on.sh 44`, or `monitor-off.sh` as needed.

The `monitor-off.sh` helper returns to `con_mode=0` and asks Android to re-enable Wi-Fi. It does not reboot.

## Validation

- RX: passed; pcap includes beacon and encrypted data frames on channel 44.
- Injection: not yet passed; `sendto()` accepted a wildcard probe request, but no TX counter increase or outgoing TX capture was observed.
- No module was replaced, no firmware/calibration file was changed, and no boot partition was flashed.

Reference QCACLD source branch inspected: `android-14-release-u1tf34.100-35-5-3-1` (MotorolaMobilityLLC/vendor-qcom-opensource-wlan-qcacld-3.0; commit prefix `ec0b37417c4c`; archive SHA-256 `99d4ed6e9cf8473ac7150f9d961529bda098ea3124b39a91f5b21147415dcc1b`). This is a close Android 14 reference branch, not yet proven to be the exact source revision of the device's installed module.
