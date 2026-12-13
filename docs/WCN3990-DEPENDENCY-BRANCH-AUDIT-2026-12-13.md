# WCN3990 dependency branch audit

Date: 2026-12-13
Target build: `U1TFS34.100-35-14-1-14`

## Live GitHub branch inventory

Queried the branch lists of the four Motorola WLAN source repositories through the authenticated GitHub API.

| Repository | Matching U1TF branch | Result |
|---|---|---|
| `vendor-qcom-opensource-wlan-qcacld-3.0` | `android-14-release-u1tf34.100-35-5-3-1` | Present |
| `vendor-qcom-opensource-wlan-platform` | `android-14-release-u1tf34.100-35-5-3-1` | Present |
| `vendor-qcom-opensource-wlan-qca-wifi-host-cmn` | none | No matching U1TF/U1TFS branch in returned full branch inventory |
| `vendor-qcom-opensource-wlan-fw-api` | none | No matching U1TF/U1TFS branch in returned full branch inventory |

The host-common and FW-API repositories do publish many Android 14 branches, but their branch inventories do not contain the target U1TF build family. Their current public default branches are README-only placeholders. Therefore selecting an arbitrary Android 14 branch would not establish ABI compatibility.

## Interpretation

The public QCACLD and platform branches identify the likely source family, but they do not pin the required sibling dependency revisions. The installed module fingerprint `cmn:Ic393d699a2` remains insufficient to identify a full Git commit. No matching FW-API revision was recovered.

The branch inventory does not rule out an unpublished CI checkout, a source snapshot embedded in a vendor build workspace, or a dependency commit included in a kernel/vendor superproject manifest. Those remain the appropriate recovery targets.

## Decision

- Do not substitute `master`, a random Android 14 branch, or a different device's branch for host-common or FW-API.
- Do not add a monitor TX adapter against guessed `struct ol_txrx_ops`, CDP callbacks, WMI command IDs, or descriptor definitions.
- Continue with source-level documentation and non-invasive device evidence collection only until the exact dependency lock or source revisions are recovered.

## Evidence and reproducibility

Repositories queried:

- `https://github.com/MotorolaMobilityLLC/vendor-qcom-opensource-wlan-qcacld-3.0`
- `https://github.com/MotorolaMobilityLLC/vendor-qcom-opensource-wlan-platform`
- `https://github.com/MotorolaMobilityLLC/vendor-qcom-opensource-wlan-qca-wifi-host-cmn`
- `https://github.com/MotorolaMobilityLLC/vendor-qcom-opensource-wlan-fw-api`

This is a branch-name inventory, not proof that a particular commit matches the installed binary. The exact dependency commit IDs and manifest are still missing.
