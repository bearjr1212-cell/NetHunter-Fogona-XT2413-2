# WCN3990 packet-injection patch roadmap (not yet implemented)

Target: Motorola moto g play 2024 / fogona / XT2413-2 / Android 14 / Qualcomm SM6225 / WCN3990 / QCACLD 3.0.

## Verified runtime

- Global monitor mode previously produced radiotap frames and captured real beacons and encrypted data frames on channel 44 (5220 MHz).
- The latest status recheck reports `wlan0` DOWN with `link/ieee802.11/radiotap`; `con_mode=4` remains configured. Do not assume interface is currently capturing while DOWN.
- A one-shot raw probe request returned success from `sendto()`, but no TX counter increase or independent over-the-air reception was observed. This is not proof of injection.
- The loaded vendor module is `qca_cld3_wlan.ko`, SHA-256 `5b32ce0cad16707eab744993f0b61971272bed5d6697930fe88c875b9bd42320`, build ID `fd9e1b6b53f19050e9e4c362b5fa881d663ebe7d`, SCM string `g1cf1a5c7cecc`.
- Module vermagic is `5.15.185-12424-gae34a7a07628 ... modversions aarch64`; runtime kernel is `5.15.167-android13-8-00004-gc45ba1d7a722-ab13116688`. This mismatch requires KMI/symbol CRC validation before any module replacement; it is not by itself proof of incompatibility because the current module is loaded.

## Source and implementation findings

- The available Motorola QCACLD Android 14 reference branch is not proven to match the installed module revision.
- In that source, `wlan_mon_drv_ops` deliberately has no `.ndo_start_xmit`; normal station ops use `hdd_hard_start_xmit`.
- The datapath explicitly warns: `No Tx in monitor mode, otherwise results in target assert.` It also changes peer/intrabss forwarding behavior in global monitor mode.
- Therefore, adding `.ndo_start_xmit = hdd_hard_start_xmit` to monitor ops is rejected as unsafe.
- `wlan_hdd_mgmt_tx` is a cfg80211 management-frame route. It is not a generic raw 802.11 data-frame injection API.
- `WLAN_FEATURE_PKT_CAPTURE` is capture/telemetry plumbing, including TX-completion capture. Enabling it does not implement RF injection.
- Installed binary strings include `WMI_PDEV_FRAME_INJECT_CMDID` and management-TX symbols, but this does not establish runtime firmware capability or source-level API semantics.
- Motorola's `-1-21` kernel source release is publicly confirmed, while the exact installed `-1-14` source mapping remains unconfirmed. The `-1-21` source is a reference only, not a substitute for matching module source.

## Patch stack status

1. `0001-fogona-enable-pkt-capture-v1.patch`: candidate configuration patch only. `patch --dry-run` passes against the available Motorola QCACLD reference tree. It enables packet-capture v1; it is not an injection patch and has not been built or applied to the live driver.
2. `references/enable_monitor_mode.community.patch`: redundant against the available reference config; monitor support is already enabled there.
3. No raw-injection code patch is accepted yet. Adding a speculative TX callback or bypassing firmware service checks would be unsafe.

## Required gates before a real injection patch

1. Obtain exact `-1-14` kernel and QCACLD source mapping, or vendor-confirmed SCM mapping for the installed module.
2. Match QCACLD `cmn`, host-common, fw-api, target platform, and firmware API revisions.
3. Establish actual firmware WMI service-ready capabilities through supported runtime diagnostics.
4. Trace `WMI_PDEV_FRAME_INJECT_CMDID`, command payload layout, vdev/peer requirements, completion/error path, and monitor-vdev restrictions in matched source.
5. Implement only a firmware-supported TX route, with strict frame validation, regulatory/channel checks, bounded rate limiting, completion accounting, and a runtime disable switch.
6. Build offline with the matching Android Clang/KMI; compare `Module.symvers`, symbol CRCs, imports, exports, vermagic, and dependencies.
7. Test on a controlled lab channel using an independent receiver and verify actual RF reception; do not equate syscall success with injection.
8. Update rollback package and obtain explicit user approval before replacing the live WLAN module or flashing anything.

## Safety state

No live module, firmware/calibration blob, boot partition, splash, animation, or audio was changed. No reboot was performed. Do not bypass firmware capability checks, spoof WMI service bits, or remove the monitor-mode TX guard. Monitor RX is previously verified; injection remains unverified.
