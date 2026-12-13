# Device Work Artifact Inventory — 2026-12-13

This inventory accompanies the source, configuration, patch, and research artifacts collected from the Fogona NetHunter workspace on the user's Moto G Play 2024.

## Included in this repository
- The extracted working copy of the existing NetHunter-Fogona repository, including Windows build/setup scripts, AOSP GKI build helper, build status, configs, and previously committed image/unpack artifacts.
- artifacts/device-work-2026-12-13/manifests/: source-match audits, build target metadata, effective kernel configs, config audits, checksums, and WCN3990 research revisions.
- patches/, tools/, and wcn3990-patchkit/: monitor-mode capture patch proposals, configuration fragments, helper scripts, probe source/binary, roadmap, and validation notes.
- wcn3990-research/: extracted QCACLD U1TF research tree, source archive, and probe sources.
- logs/: textual/JSON source and module metadata, build/config merge logs, and WCN3990 device provenance. Raw packet captures and binary vendor modules are not included.
- config-validation/: final .config/.config.old snapshots and merge logs from the named configuration validation runs.
- device-extracts/: running kernel config, local backup checksum manifest, and WLAN module/firmware provenance metadata.
- source-archives/: extracted kernel headers and QCACLD source archive.

## Deliberately not published in this public repository
The device workspace also contains stock boot/vendor_boot/init_boot/dtbo/vbmeta partition images, extracted vendor module bundles, proprietary WLAN firmware binaries, and raw packet captures. These are intentionally excluded from the public source commit: they are device firmware/backups or may contain nearby-device identifiers and captured traffic. Their presence, paths, and checksums can be recorded locally, but publishing their binary contents is not required to preserve the source changes or reproduce the source-level investigation.

The full Motorola kernel source archive is retained in the local workspace. It is a large source snapshot and will be attached separately as a GitHub release asset if the release upload completes; it is not duplicated in the normal Git history.

## Evidence status
The exact installed -14 host-common and fw-api dependency revisions, and the firmware's raw monitor TX contract, remain unresolved. The included patches and roadmap are research artifacts, not a claim that packet injection is working.

## Credential hygiene
The checked-out project configuration contained a hard-coded GitHub personal access token. The working copy now replaces that value with a revocation placeholder and does not publish the token value. Because the previous value exists in the repository's earlier commit history, revoke that old token in GitHub immediately; changing the current file does not invalidate a leaked token or erase historical commits.
