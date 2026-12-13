# WCN3990 injection research update r2 — 2026-12-13

Target: moto g play 2024 / fogona / XT2413-2 / Android 14 build U1TFS34.100-35-14-1-14.

## New installed-module provenance
- Module: /vendor_dlkm/lib/modules/qca_cld3_wlan.ko (module name wlan)
- SHA-256: 5b32ce0cad16707eab744993f0b61971272bed5d6697930fe88c875b9bd42320
- GNU build ID: fd9e1b6b53f19050e9e4c362b5fa881d663ebe7d
- SCM version: g1cf1a5c7cecc
- Vermagic: 5.15.185-12424-gae34a7a07628 SMP preempt mod_unload modversions aarch64
- Runtime kernel: 5.15.167-android13-8-00004-gc45ba1d7a722-ab13116688
- Current global con_mode: 4; wlan0 is DOWN at the last check and exposes radiotap link type.
- Firmware-related hashes:
  - bdwlan_fogona_ipa.bin: 962b5a6829190ba8b64c84d41c29248571e8bf7ec778d5f162cc5cfaba86a686
  - bdwlan_fogona_epa.bin: 411677bd19a34eb9baba36ee5a70ac4b2192cad422defeb912bfae5422c87b8d
  - wlanmdsp.mbn: 5f4144b03741c7b2d06af47e4de458feaea732c43220576c38c8b945efb537df

## Stronger source clues from installed module strings
The loaded binary contains symbols/strings for:
- wlan_mgmt_txrx_mgmt_frame_tx
- wlan_cfg80211_mgmt_tx / __wlan_hdd_mgmt_tx
- WMI_MGMT_TX_CMDID / WMI_MGMT_TX_SEND_CMDID / WMI_MGMT_TX_COMP_TYPE_*
- WMI_PDEV_FRAME_INJECT_CMDID
- WMI_SERVICE_MGMT_TX_WMI capability selection and completion handlers
- WCN3990, WCN3990_V1, WCN3990_V2, WCN3990_V2.1 identifiers
- Explicit diagnostics for unsupported management TX in monitor/FTM mode, monitor-vdev lifecycle, and monitor-mode concurrency restrictions.
- Build-path strings identify a newer tree layout under kernel_platform/msm-kernel/../../vendor/qcom/opensource/wlan/qcacld-3.0/cmn/...

These strings prove the binary contains the named code paths/diagnostics; they do NOT prove the active firmware advertises the WMI management-TX service or that raw data-frame injection is supported.

## Reference source comparison
The downloaded Android 14 Motorola QCACLD source contains the generic management TX stack and symbols corresponding to several installed-module strings, but it does not contain a direct textual definition of WMI_PDEV_FRAME_INJECT_CMDID in the searched tree. The installed module's newer `cmn` source layout and WCN3990 variant strings show that the downloaded branch is not sufficient to claim exact source equivalence.

The standard cfg80211 management-TX route is a management-frame path, not proof of arbitrary 802.11 data-frame injection. Do not treat successful management TX as full aireplay-ng/aircrack-ng injection support.

## Public source discovery
- Public Motorola issue #751 confirms publication of kernel source for U1TFS34.100-35-14-1-2.
- Public Motorola issue #881 confirms publication of kernel source for the later U1TFS34.100-35-14-1-21 tag, MMI-U1TFS34.100-35-14-1-21.
- No public result located so far confirms an exact published source tag for installed build U1TFS34.100-35-14-1-14.
- A phone-side GitHub API fetch was attempted but failed because the device could not connect to api.github.com. No remote repository was changed or cloned during that attempt.

## Revised checklist
1. Device/build/module inventory and partition backups — done.
2. Passive monitor RX proof — previously done.
3. Preserve module hash/build ID/SCM version/firmware hashes — done.
4. Locate exact -1-14 kernel/QCACLD source — unresolved; public source tags -1-2 and -1-21 are confirmed, exact -1-14 not confirmed.
5. Obtain matching QCACLD `cmn`, host-common, fw-api and platform repositories — pending.
6. Establish actual runtime WMI service bits and firmware build/API — pending; binary strings are not runtime capability evidence.
7. Trace WMI_PDEV_FRAME_INJECT_CMDID and monitor-vdev TX restrictions in exact source — pending.
8. Separate management-frame TX capability from arbitrary raw data-frame injection — analysis established; implementation pending.
9. Design a guarded, firmware-compatible TX path with completion and rate limits — not started.
10. Compile exact AOSP GKI + vendor WLAN module offline and validate KMI/CRC/dep closure — not started.
11. Independent over-the-air TX verification — not started.
12. Update patchkit and rollback instructions — pending.
13. No live module replacement, firmware modification, partition flashing, or reboot without explicit approval — unchanged.

## Safety / stability
Do not bypass monitor-mode guards, spoof WMI service bits, or force PDEV frame-injection commands. Do not infer raw TX support from strings alone. Do not alter firmware blobs or live modules while exact source/API matching is unresolved.
