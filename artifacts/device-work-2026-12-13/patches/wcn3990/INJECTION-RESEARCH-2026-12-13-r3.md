# WCN3990 injection research update r3 — 2026-12-13

Target: moto g play 2024 / fogona / XT2413-2 / Android 14 build U1TFS34.100-35-14-1-14.

## Runtime recheck
- DroidBridge/Magisk runtime is ready; root command execution and network capture/inject capabilities are advertised by the host.
- Running kernel: `5.15.167-android13-8-00004-gc45ba1d7a722-ab13116688`.
- `wlan0` remains DOWN and reports `link/ieee802.11/radiotap`.
- `wlan` module remains loaded from `/vendor_dlkm/lib/modules/qca_cld3_wlan.ko`; dependencies `icnss2,cfg80211,cnss_prealloc,cnss_nl,cnss_utils` are loaded.
- The module reports vermagic `5.15.185-12424-gae34a7a07628 SMP preempt mod_unload modversions aarch64`, which differs from `uname -r`. Since the module is currently loaded, this is not proof of present incompatibility; it is a mandatory ABI/KMI/CRC validation item before any replacement build.
- No WMI/injection/monitor diagnostic messages were present in the accessible dmesg filter at this check. This does not establish absence of capability; logs may be unavailable or emitted earlier.
- Attempted GitHub API access from the phone again failed at TCP connect to api.github.com:443, even with the previously used address override. No repository fetch or remote change occurred.

## Source publication status
- Exact `U1TFS34.100-35-14-1-14` source publication remains unconfirmed.
- Motorola has confirmed publication of `MMI-U1TFS34.100-35-14-1-21` in issue #881, and the earlier `-1-2` source in issue #751. These are neighboring releases, not proof that the `-1-14` binary matches either source.
- PhoneCopy lists the installed `-1-14` build and adjacent `-1-16`, `-1-18`, and `-1-21` releases, but this is build inventory only, not source provenance.
- A recent public ath10k report describes WCN3990 monitor-vdev firmware assertions on a different SDM845/ath10k stack. It is not direct evidence about this device's QCACLD stack, but it reinforces that monitor-vdev command ordering and firmware compatibility are sensitive. Do not transplant ath10k or generic hidden-vdev workarounds.
- A community QCACLD-3.0 injection article describes a hidden-STA approach based on firmware management-TX vdev-type checks. Treat as an unverified, platform-specific research lead only; do not implement or bypass firmware checks without matching source and controlled validation.

## Next gate
1. Obtain exact `-1-14` source or a vendor-confirmed source mapping; if unavailable, compare `-1-21` and `-1-2` only as references.
2. Match QCACLD cmn, host-common, fw-api, and target platform revisions to the installed module SCM/build identifiers.
3. Establish runtime WMI service advertisement and firmware/API identity using supported diagnostics, not string presence.
4. Trace the `WMI_PDEV_FRAME_INJECT_CMDID` path, monitor-vdev TX restrictions, frame format, completion path, and firmware error handling in matched source.
5. Only then draft guarded patches. Preserve all existing firmware checks and monitor RX behavior.

## Safety state
No live WLAN settings changed during this recheck. No module, firmware, partition, boot image, splash, animation, or audio was changed. No reboot was performed. Injection remains unverified; independent over-the-air reception is still required for proof.

## Additional QCACLD reference-tree inspection (neighboring -1-2-derived tree)
- `core/hdd/src/wlan_hdd_main.c` defines `wlan_mon_drv_ops` with only `.ndo_open`, `.ndo_stop`, and `.ndo_get_stats`; it deliberately has no `.ndo_start_xmit`.
- The normal station netdev uses `.ndo_start_xmit = hdd_hard_start_xmit`, but monitor mode switches to the receive-only monitor ops.
- `core/dp/txrx/ol_txrx.c` explicitly documents that transmitting in global monitor mode can cause a target assert; when monitor mode creates the self-peer it sets `disable_intrabss_fwd` to true.
- The cfg80211 `wlan_hdd_mgmt_tx` path is separate and calls `wlan_cfg80211_mgmt_tx`; it is management-frame transmission, not the normal raw data-frame ndo path.
- This confirms the generic community suggestion to simply add `ndo_start_xmit = hdd_hard_start_xmit` to monitor ops is unsafe for this reference source. It would route monitor-originated packets into a datapath that the driver itself documents as unsafe in monitor mode.
- `WLAN_FEATURE_PKT_CAPTURE` code inspected in `ol_tx_send.c` is TX-completion capture/telemetry, not an RF injection implementation. Enabling it is not an injection fix.
- No patch was added for raw injection: the only defensible next patch must use a firmware-supported WMI transmit path with validated vdev/peer state and completion/error handling, based on matched source.
