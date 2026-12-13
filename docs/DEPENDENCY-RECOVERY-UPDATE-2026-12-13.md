# WLAN dependency recovery update — 2026-12-13

## Scope

Follow-up investigation for the Moto G Play 2024 (fogona, XT2413V), installed build
`U1TFS34.100-35-14-1-14`, WLAN driver `2.0.9.21O`, and installed module
fingerprints `cld:I7979fa84af` / `cmn:Ic393d699a2`.

## New public-repository checks

The Motorola organization exposes these repositories:

- `MotorolaMobilityLLC/vendor-qcom-opensource-wlan-qca-wifi-host-cmn`
- `MotorolaMobilityLLC/vendor-qcom-opensource-wlan-fw-api`

The GitHub repository integration reports the following default-branch state:

| Repository | Default-branch commit | Commit message | README content |
|---|---|---|---|
| wlan-qca-wifi-host-cmn | `8b017b0e7681e920955895c1cfd727e88ed0d824` | Initial commit | Repository-name placeholder only |
| wlan-fw-api | `9c8e55988f04b620c1d1378cc4872d40c88ba748` | Initial commit | Repository-name placeholder only |

Branch searches for `u1tf` and `34.100-35` returned no branches in either repository. GitHub commit search for `Ic393d699a2` and code search for that fingerprint or the exact installed build ID returned no matches.

These results do **not** prove the source never existed or that no private/hidden CI artifact exists. They establish only that the currently exposed public default-branch content and searchable public branch/commit metadata do not provide the required source revisions.

## Consequence

Do not substitute an unrelated Qualcomm CAF, Sony, Surface Duo, or older Motorola branch and label it as the exact dependency. Such trees may help with comparative research, but they cannot establish the installed module's ABI or callback layout.

The exact host-common and firmware-API revisions remain unverified. The required recovery inputs are still one of:

1. Original `.repo/manifest.xml` or `repo manifest -r` from the U1TFS build workspace.
2. CI checkout/dependency metadata or logs naming immutable commit SHAs.
3. The original host-common and fw-api Git checkouts, including Git metadata.
4. A Motorola-published source bundle tied to this exact build fingerprint.

## Safety / implementation disposition

No source tree was relabelled as exact. No monitor-TX implementation, firmware command, module replacement, RF transmission test, flash, or reboot was performed. Monitor RX evidence remains separate from TX/injection capability. Packet injection remains unverified.

## References

- Motorola host-common repository: https://github.com/MotorolaMobilityLLC/vendor-qcom-opensource-wlan-qca-wifi-host-cmn
- Motorola fw-api repository: https://github.com/MotorolaMobilityLLC/vendor-qcom-opensource-wlan-fw-api
- Device investigation and final checklist: see adjacent documents in this repository.
