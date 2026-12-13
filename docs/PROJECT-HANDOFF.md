# NetHunter Fogona XT2413V — Project Handoff

## Scope
Build and validate a NetHunter-capable kernel for the Motorola moto g play (2024), codename Fogona, model XT2413V, Qualcomm SM6225 / Snapdragon 680, Android 14. A major investigation target is whether the shipped WCN3990 WLAN stack supports monitor-mode receive and raw 802.11 transmit/injection.

## Confirmed device identity
- Device: Motorola moto g play (2024), codename `fogona`
- Build fingerprint: `motorola/fogona_g/fogona:14/U1TFS34.100-35-14-1-14/fdc32-406269:user/release-keys`
- Android SDK: 34
- ABI: arm64-v8a
- Target build: `U1TFS34.100-35-14-1-14`

## Repository contents observed
- `config/nethunter-fogona.config.fragment`: NetHunter kernel config fragment.
- `downloaded-web/config/stock-fogona.config`: captured stock configuration.
- `scripts/patch-and-build-local.sh`: local build helper.
- `scripts/session-ses_d99c.md`: large prior investigation/build session log.
- `boot-nethunter*.img`, `unpacked/kernel`, `unpacked/ramdisk`: existing image artifacts.

The build helper references source tree `kernel-msm-MMI-U1TFS34.100-35-14-1-21`, Clang `clang-r450784e`, and AArch64 GCC 4.9. That is a later -21 source baseline, not proof of an exact -14 build. Do not describe it as a reproducible build of the installed -14 firmware without matching source and configuration evidence.

## Build status and evidence standard
This handoff does not claim a fresh successful kernel build or successful on-device boot. A valid build record should retain:
1. Exact kernel source URL, tag, commit, and dirty-tree diff.
2. Exact toolchain versions and paths.
3. Final merged .config and config diff.
4. Complete build log and exit status.
5. kernelrelease, module list, vermagic, and relevant symbol/version data.
6. Image hashes and boot/test results from the target device.

A module compiling is not proof that the module loads, that the WLAN firmware accepts a command, or that a frame is transmitted over the air.

## WLAN investigation status
The QCACLD source and module fingerprint have been identified, but the exact matching qca-wifi-host-cmn and fw-api revisions for the installed -14 build remain unresolved. Recover the original pinned manifest or CI checkout metadata before treating public nearby branches as ABI-compatible.

Required investigation sequence:
1. Pin QCACLD, host-common, fw-api, kernel, and firmware revisions to the installed build.
2. Trace cfg80211 management TX into the exact WMA/WMI implementation.
3. Identify firmware command definitions, capability gates, and accepted frame categories.
4. Trace the WCN3990 raw-data descriptor and HTT TX path.
5. Locate the matching CDP/OL monitor operations ABI and callback definitions.
6. Establish whether a supported vdev provides valid peer, ring, descriptor, completion, and resource context.
7. Implement a dedicated monitor TX path only if the exact ABI and firmware contract support it.
8. Validate monitor RX, TX completion, firmware logs, and over-the-air behavior on an authorized test network.

## Immediate next steps
- Preserve the exact device fingerprint and collect WLAN module metadata and firmware filenames/hashes.
- Recover the original -14 `.repo/manifest.xml`, `repo manifest -r`, CI checkout logs, or build workspace metadata.
- Resolve the full host-common and fw-api commits; the abbreviated `Ic393d699a2` string is a Gerrit Change-Id-style identifier, not a Git commit SHA.
- Build against the exact kernel ABI and retain reproducible logs.
- Test in a controlled lab using networks and devices you own or are authorized to assess.

## Source repositories
- QCACLD: https://github.com/MotorolaMobilityLLC/vendor-qcom-opensource-wlan-qcacld-3.0
- Host common: https://github.com/MotorolaMobilityLLC/vendor-qcom-opensource-wlan-qca-wifi-host-cmn
- Firmware API: https://github.com/MotorolaMobilityLLC/vendor-qcom-opensource-wlan-fw-api
- Kernel: https://github.com/MotorolaMobilityLLC/kernel-msm

## Evidence discipline
Keep observed facts, source-derived facts, hypotheses, and unverified proposals separate. Do not claim monitor-mode injection works until the exact TX datapath is implemented and verified on the device.
