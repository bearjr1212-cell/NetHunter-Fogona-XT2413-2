# WCN3990 Monitor RX / Raw TX Investigation

## Objective
Determine, for the exact WLAN driver, host-common, firmware API, kernel, and firmware revisions shipped on Fogona build `U1TFS34.100-35-14-1-14`, whether WCN3990 supports monitor-mode receive and raw 802.11 frame transmission. This document records an investigation plan and known evidence; it does not claim packet injection is currently working.

## Target device and build
- Device: Motorola moto g play (2024), Fogona / XT2413V
- SoC: Qualcomm SM6225 (Snapdragon 680)
- Android: 14, SDK 34
- Installed build fingerprint: `motorola/fogona_g/fogona:14/U1TFS34.100-35-14-1-14/fdc32-406269:user/release-keys`

## Known QCACLD identification
- Repository: https://github.com/MotorolaMobilityLLC/vendor-qcom-opensource-wlan-qcacld-3.0
- Branch: `android-14-release-u1tf34.100-35-5-3-1`
- Commit: `ec0b37417c4c10ca6ce4ab7da5b499623b821275`
- Change-Id: `I7979fa84af0295d21d4afe1b876af494a5b8fed8`
- Driver version string: `2.0.9.21O`
- Module fingerprint: `cld:I7979fa84af cmn:Ic393d699a2 scmversion:g1cf1a5c7cecc`

Important: `Ic393d699a2` is a Gerrit Change-Id-style abbreviated identifier, not a Git SHA. It does not uniquely identify the host-common Git commit. The exact matching host-common and fw-api commits have not yet been proven.

## Dependency repositories
- QCACLD: https://github.com/MotorolaMobilityLLC/vendor-qcom-opensource-wlan-qcacld-3.0
- Host common: https://github.com/MotorolaMobilityLLC/vendor-qcom-opensource-wlan-qca-wifi-host-cmn
- Firmware API: https://github.com/MotorolaMobilityLLC/vendor-qcom-opensource-wlan-fw-api
- Kernel: https://github.com/MotorolaMobilityLLC/kernel-msm
- Motorola source index: https://github.com/MotorolaMobilityLLC/readme

## What is established vs unresolved
Established:
- The QCACLD branch and commit above are publicly identifiable.
- The module fingerprint records separate driver and common-source identifiers.
- Motorola WLAN source layouts use separate host-common and fw-api roots.
- A later Fogona kernel source release exists for `MMI-U1TFS34.100-35-14-1-21`; it is not automatically interchangeable with installed -14.
- The installed device is on the exact -14 build fingerprint stated above.

Unresolved:
- Exact qca-wifi-host-cmn commit corresponding to `Ic393d699a2`.
- Exact fw-api commit and firmware API revision.
- Exact WCN3990 firmware image build and its raw TX capability contract.
- Exact monitor-vdev TX support and required CDP/OL callbacks for this source combination.
- Which management-frame categories the firmware accepts through the installed TX interface.

## Required source trace
1. Find `wlan_cfg80211_mgmt_tx()` and the exact registered cfg80211 ops.
2. Follow the call chain through WMA into the exact WMI command implementation.
3. Identify WMI command/event definitions and firmware capability checks for each frame type.
4. Trace raw-data TX through the WCN3990 descriptor format, HTT enqueue, completion, and resource handling.
5. Locate the matching shared CDP/OL headers defining `struct ol_txrx_ops` and `ol_txrx_rx_mon_fp`; verify field order, callback signatures, guards, and include dependencies.
6. Establish whether a supported non-monitor vdev can supply a valid TX context, or whether a monitor vdev has a complete supported TX path.
7. Confirm peer mapping, descriptor allocation, ring selection, completion, credit/resource accounting, and firmware rejection handling.
8. Only then design a patch against the exact source ABI.

## Artifacts needed to pin the original -14 build
Preferred evidence:
- Original `.repo/manifest.xml` and `repo manifest -r` output from the -14 build workspace.
- CI checkout logs showing exact project revisions.
- Original `.repo/manifests`, project metadata, and relevant build logs.
- Full module build metadata and firmware file hashes.

Useful commands from the original source workspace:
```sh
repo manifest -r -o u1tfs-pinned-manifest.xml
grep -RniE 'Ic393d699a2|qca-wifi-host-cmn|fw-api|qcacld' .repo out 2>/dev/null
```

## Validation checklist
- [ ] Exact kernel source revision pinned.
- [ ] Exact QCACLD revision pinned.
- [ ] Exact host-common revision pinned.
- [ ] Exact fw-api revision pinned.
- [ ] Firmware filenames, versions, and hashes recorded.
- [ ] cfg80211 management TX call graph documented from the exact checkout.
- [ ] WMA/WMI command and accepted frame types established.
- [ ] WCN3990 HTT descriptor and completion path established.
- [ ] Matching CDP/OL monitor ABI and callback layout verified.
- [ ] Valid vdev/peer/ring/descriptor context established.
- [ ] Patch compiles against the exact headers and kernel configuration.
- [ ] Monitor RX and TX tested with logs on the target device.
- [ ] Over-the-air behavior verified in an authorized lab.

## Current conclusion
The exact -14 host-common and fw-api revisions and the firmware raw-TX contract remain unverified. Do not treat a callback declaration, a successful compile, or monitor-mode RX as proof of raw monitor TX or packet injection. The next decisive step is recovering the original pinned manifest or equivalent CI/build metadata.
