# Fogona kernel source / KMI matching audit — 2026-12-13

## Device and source baseline
- Installed device build: `U1TFS34.100-35-14-1-14` (`fdc32-406269` fingerprint suffix).
- Installed kernel release: `5.15.167-android13-8-00004-gc45ba1d7a722-ab13116688`.
- Available Motorola source archive: `src/motorola-u1tfs34-1-2/source.tar.gz` (extracted tree at `src/motorola-u1tfs34-1-2/tree`).
- The available source tree Makefile reports `VERSION=5`, `PATCHLEVEL=15`, `SUBLEVEL=167`; this matches the running kernel's base `5.15.167`.
- Motorola's published source issue identifies this source release as build `U1TFS34.100-35-14-1-2`, not the installed `-1-14` build.

## Interpretation
The exact base kernel version match materially improves confidence that the `-1-2` source is a useful kernel baseline for this device. It does **not** prove that the installed `-1-14` source is identical: vendor patches, config, generated headers, KMI exports, and symbol CRCs may differ between OTA releases. Do not build/reload/flash a replacement module or boot image on this basis alone.

## GKI ABI / symbol whitelist
- The source tree contains `android/abi_gki_aarch64`, `android/abi_gki_aarch64_qcom`, and `android/abi_gki_aarch64_moto`.
- The Motorola-specific list contains two symbols: `__traceiter_android_vh_tune_mmap_readaround` and `__tracepoint_android_vh_tune_mmap_readaround`.
- `manifests/gki-symbol-whitelist-audit.txt` records a conservative reconstruction of `android/abi_symbollist.raw` from the source ABI lists: 2,799 unique symbols (138 generic, 2,785 Qualcomm, 2 Motorola, with overlap). This is not a byte-identical recovery of the missing generated build artifact and must not be represented as the exact `-1-14` whitelist.
- Existing vendor-module KMI audit records for `cfg80211.ko`: 191 matching CRCs, 0 mismatches, 0 symbols outside the compared GKI ABI set.
- Existing audit record for `qca_cld3_wlan.ko`: 366 matching CRCs, 0 mismatches, 81 symbols outside the compared GKI ABI set. These 81 require provenance/ownership resolution; the aggregate `OK` label does not establish that a rebuilt WLAN module will link or load.
- `icnss2.ko`: 163 matching CRCs, 0 mismatches, 91 symbols outside the compared GKI ABI set.

## WCN3990 / injection gate
- Monitor RX has previously been verified on the stock driver, but the latest check found `wlan0` down; no claim of current capture state.
- The neighboring QCACLD source explicitly excludes TX on the monitor netdev due to target assertion risk and does not provide a safe raw injection implementation.
- No raw injection patch has been created. A valid implementation still requires the matching QCACLD + host-common + fw-api + platform source revisions and evidence of firmware-supported frame injection semantics, including completion/error handling.

## Current disposition
- Safe static audit only; no kernel build, module replacement, firmware modification, partition write, flash, or reboot performed.
- Next technical requirement: obtain Motorola's exact `-1-14` kernel and WLAN component source/tag mapping, or establish a documented source equivalence to `-1-2` through source diffs and runtime/export CRC validation. Then resolve all 81 WLAN and 91 ICNSS2 out-of-list symbol references before considering a build.

## Installed WLAN binary identity — additional evidence (2026-12-13)
- Inspected the actual installed `/vendor_dlkm/lib/modules/qca_cld3_wlan.ko` read-only.
- Embedded host driver version: `2.0.9.21O`.
- Embedded component revision labels: `cld:I7979fa84af` and `cmn:Ic393d699a2`.
- Embedded SCM label: `scmversion=g1cf1a5c7cecc`.
- The available neighboring QCACLD source's `core/mac/inc/qwlan_version.h` also defines `QWLAN_VERSIONSTR` as `2.0.9.21O` (header SHA-256 recorded in the command output / source archive; source is still not proven byte-identical to the installed build).
- The component IDs are concrete revision fingerprints, but the source archive has no retained `.git` metadata and public lookup did not resolve either ID to an exact source commit. They remain unmatched.
- Binary string inspection finds `WMI_PDEV_FRAME_INJECT_CMDID`, `WLAN_PKT_CAPTURE_ID`, `pkt_capture`, and an error log for a frame-inject WMI send. It also contains radiotap helpers. These strings establish that the binary includes references to these code paths, but do not establish that the firmware advertises the service, that the path is reachable for WCN3990, or that a safe raw data-frame TX implementation exists.
- Symbol inspection found crash-injection routines (`wma_crash_inject`, `wmi_crash_inject`, `wmi_unified_send_injector_frame_config_cmd`) but did not expose a clearly named raw 802.11 frame-injection routine. Crash injection is unrelated and must not be confused with RF frame injection.
- No RF transmission test or WMI command was issued; no live state changed.

## Updated source-match assessment
The exact host driver version match (`2.0.9.21O`) is strong evidence that the available QCACLD branch is close to, or shares a common source snapshot with, the installed module. It is not enough to validate the exact `cld` and `cmn` component revisions. The two embedded revision IDs plus the kernel SCM ID must be matched to source commits or otherwise validated with reproducible source/binary provenance before rebuilding the WLAN module.

## Public Motorola GitHub source-history check — 2026-12-13
- Connected GitHub access confirmed the public Motorola repositories exist: `MotorolaMobilityLLC/vendor-qcom-opensource-wlan-qcacld-3.0` and `MotorolaMobilityLLC/vendor-qcom-opensource-wlan-qca-wifi-host-cmn`.
- The QCACLD repository exposes many Android 10–17 branches, including Android 14 branches. Its default branch is the legacy `nougat-7.1.1-release-nash`, so the default branch is not an appropriate source base for this Android 14 device.
- Fetching `core/mac/inc/qwlan_version.h` from the default branch reports `5.1.0.59J`, which does not match the installed binary's `2.0.9.21O`. This concretely rejects using the default-branch snapshot as the matching tree.
- GitHub commit searches for `7979fa84af`, `c393d699a2`, and `g1cf1a5c7cecc` returned no results. Targeted code searches for `WMI_PDEV_FRAME_INJECT_CMDID` in the Motorola org and in the QCACLD repository returned no results. These negative searches are not proof that the code/commit does not exist; code indexing and abbreviated-hash search coverage may be incomplete.
- The source branch inventory includes Android 14 branches, including `android-14-release-u1tf34.100-35-5-3-1`; branch naming alone is not evidence it matches build `U1TFS34.100-35-14-1-14`. No branch was selected or cloned.
- The fetched public `ol_tx.c` includes `ol_tx_reinject` and an explicit standard TX path, but that is not proof of a raw monitor-mode injection contract. The previously observed monitor-netdev no-TX warning remains controlling.
- Host-common default branch README contains only the project name; it does not identify a source revision or compatibility mapping.
- Result: public repository discovery improved, but exact component source mapping remains unresolved. No device state or radio state was changed.

## Build/injection decision
- Do not choose an Android 14 branch by release-name resemblance. First compare its driver version header, submodule/component revisions, firmware API headers, and relevant WCN3990 target configuration against the installed binary and matching vendor firmware.
- Keep packet-capture v1 and monitor RX work separate from RF TX. No new raw injection patch is justified by the available public evidence.
- Build gate remains closed: exact kernel/KMI compatibility and WLAN external-symbol ownership remain unresolved.
