# Host-common Change-ID lookup — 2026-12-14

## Result: change identified, commit not unique

The installed `qca_cld3_wlan.ko` reports `cmn:Ic393d699a2`. Searching the Motorola host-common history found the full Gerrit Change-Id `Ic393d699a208bb54ff645bd8d2424b84becf5543` on at least two distinct public commits:

- Repository: `MotorolaMobilityLLC/vendor-qcom-opensource-wlan-qca-wifi-host-cmn`
- `3e62b8084b54069be7d208fa7638d1114cebce55`, on the U1SJS source line, parent `32a4c5904a28296308c824d7a1fa6530418ff3fe`.
- `63afef9dbc71b180eddc3fc1349f639fdb8aceee`, on the U1TGNS Android 14 source line, parent `698ff5b6057652efd8f00d980ac1772fb3dac5d3`.
- Both are dated `2024-09-21T02:02:42Z`, have subject `qcacmn: Fix OOB Read in util_gen_new_ie`, and change `umac/scan/dispatcher/src/wlan_scan_utils_api.c`. Their patches have the same change after normalizing the hunk line offset, but their commit SHAs and parent trees differ.

## Important distinction

The `cmn:` value identifies a Gerrit Change-ID, not a unique Git commit. These public commits identify candidate versions of that change; neither establishes which parent tree or host-common revision the original U1TFS build used. The exact manifest pin remains unknown.

The QCACLD source branch for the device family is separately identified as:

- `android-14-release-u1tf34.100-35-5-3-1`
- `ec0b37417c4c10ca6ce4ab7da5b499623b821275`

Date proximity does not prove that either host-common commit was paired with this QCACLD branch.

## Firmware API remains unresolved

The Motorola `vendor-qcom-opensource-wlan-fw-api` repository has no U1TF, U1TFS, or U1TGN branch in the inspected branch inventory. Its inspected forks also did not expose those branch names. Do not invent a firmware-API SHA or substitute an unrelated Android 14 branch without ABI validation.

## Next required evidence

1. Original `.repo/manifest.xml` or `repo manifest -r` from the U1TFS34.100-35-14 build workspace.
2. CI dependency lock/check-out logs naming host-common and FW-API revisions.
3. Alternatively, the actual source checkouts or build artifacts containing their Git metadata.

## Safety / implementation status

No driver, firmware, kernel, or partition was changed. This fingerprint resolution is source-identification evidence only; it does not prove raw monitor TX or packet injection support and does not authorize installing a speculative driver patch.

## Source links

- [U1SJS host-common commit](https://github.com/MotorolaMobilityLLC/vendor-qcom-opensource-wlan-qca-wifi-host-cmn/commit/3e62b8084b54069be7d208fa7638d1114cebce55)
- [U1TGNS host-common commit](https://github.com/MotorolaMobilityLLC/vendor-qcom-opensource-wlan-qca-wifi-host-cmn/commit/63afef9dbc71b180eddc3fc1349f639fdb8aceee)
- [U1TGNS host-common branch](https://github.com/MotorolaMobilityLLC/vendor-qcom-opensource-wlan-qca-wifi-host-cmn/tree/android-14-release-u1tgns34.42-86-3-16)
- [Device-family QCACLD branch](https://github.com/MotorolaMobilityLLC/vendor-qcom-opensource-wlan-qcacld-3.0/tree/android-14-release-u1tf34.100-35-5-3-1)
