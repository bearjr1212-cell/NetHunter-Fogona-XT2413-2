# Host-common fingerprint resolution — 2026-12-13

## Result

The installed `qca_cld3_wlan.ko` reports `cmn:Ic393d699a2`. The Motorola host-common repository contains a commit whose full Gerrit Change-Id begins with that exact fingerprint:

- Repository: `MotorolaMobilityLLC/vendor-qcom-opensource-wlan-qca-wifi-host-cmn`
- Commit: `63afef9dbc71b180eddc3fc1349f639fdb8aceee`
- Full Change-Id: `Ic393d699a208bb54ff645bd8d2424b84becf5543`
- Branch containing the commit: `android-14-release-u1tgns34.42-86-3-16`
- Commit date: `2024-09-21T02:02:42Z`
- Commit subject: `qcacmn: Fix OOB Read in util_gen_new_ie`
- Parent: `698ff5b6057652efd8f00d980ac1772fb3dac5d3`
- Changed file: `umac/scan/dispatcher/src/wlan_scan_utils_api.c`

The commit metadata and branch tip were independently queried through the authenticated Termux `gh` CLI. The full Change-Id is an exact fingerprint match for the installed module's abbreviated `cmn:` value.

## Important distinction

This resolves the host-common commit fingerprint. It does **not** establish that the original U1TFS build manifest checked out this commit or that the U1TGN branch is the exact dependency branch used for the phone's U1TFS build. Treat the SHA above as the fingerprint-matched host-common source revision, not as a reconstructed manifest pin.

The QCACLD source branch for the device family is separately identified as:

- `android-14-release-u1tf34.100-35-5-3-1`
- `ec0b37417c4c10ca6ce4ab7da5b499623b821275`

That QCACLD branch head is dated 2024-09-04, while the matching host-common commit is dated 2024-09-21. Date order alone does not prove incompatibility or compatibility.

## Firmware API remains unresolved

The Motorola `vendor-qcom-opensource-wlan-fw-api` repository has no U1TF, U1TFS, or U1TGN branch in the inspected branch inventory. Its inspected forks also did not expose those branch names. Do not invent a firmware-API SHA or substitute an unrelated Android 14 branch without ABI validation.

## Next required evidence

1. Original `.repo/manifest.xml` or `repo manifest -r` from the U1TFS34.100-35-14 build workspace.
2. CI dependency lock/check-out logs naming host-common and FW-API revisions.
3. Alternatively, the actual source checkouts or build artifacts containing their Git metadata.

## Safety / implementation status

No driver, firmware, kernel, or partition was changed. This fingerprint resolution is source-identification evidence only; it does not prove raw monitor TX or packet injection support and does not authorize installing a speculative driver patch.

## Source links

- [Fingerprint-matched Motorola host-common commit](https://github.com/MotorolaMobilityLLC/vendor-qcom-opensource-wlan-qca-wifi-host-cmn/commit/63afef9dbc71b180eddc3fc1349f639fdb8aceee)
- [Host-common branch](https://github.com/MotorolaMobilityLLC/vendor-qcom-opensource-wlan-qca-wifi-host-cmn/tree/android-14-release-u1tgns34.42-86-3-16)
- [Device-family QCACLD branch](https://github.com/MotorolaMobilityLLC/vendor-qcom-opensource-wlan-qcacld-3.0/tree/android-14-release-u1tf34.100-35-5-3-1)
