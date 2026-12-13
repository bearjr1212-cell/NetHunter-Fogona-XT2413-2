# Final dependency search — 2026-12-13

## Result
A second device-side search was performed after the public GitHub repository checks. No original U1TFS `.repo/manifest.xml`, `default.xml`, repo manifest snapshot, or `*.manifest` file was found under the Termux home, `/data/local/tmp`, or `/sdcard`.

The workspace contains only the already-known kernel source candidate (`U1TFS34.100-35-14-1-2`), QCACLD source archive, device backups, build outputs, and WCN3990 research material. The inspected source archives contain no repo manifest or Git metadata that pins the host-common and firmware-API dependencies. The QCACLD archive's `cmn` and `api` entries are relative symlinks to sibling dependency checkouts; those sibling source trees are not present in the archive/workspace.

The only build manifest-like file found is the locally-authored `manifests/build-target.env`, which explicitly marks the exact source revision unresolved. It is not original Motorola CI metadata and must not be treated as provenance evidence.

## What is now confirmed

- Public Motorola host-common/fw-api default branches do not contain the required source trees; they are placeholder repositories at initial commits.
- Public branch searches for the target U1TF release identifiers did not reveal matching branches.
- Public searches for `Ic393d699a2` and the installed firmware build ID did not identify the missing dependency commits.
- Device-side manifest/cache/archive search found no original dependency lock or repo manifest.
- QCACLD archive confirms the expected source layout depends on sibling `qca-wifi-host-cmn` and `fw-api` checkouts, but neither is included.

## Remaining hard blockers

1. Obtain the original Motorola build workspace, CI logs/artifacts, repo manifest, or exact sibling Git checkouts.
2. Recover the full host-common and firmware-API commit IDs and verify their Change-Ids against the installed module fingerprints.
3. With those exact dependencies, compile/inspect the actual CMN callback ABI and firmware WMI command definitions.
4. Establish firmware TX support and validate over-the-air transmission with an independent receiver before claiming packet injection.
5. Recover exact installed kernel source/KMI/signing inputs and matching Clang 14 toolchain before any replacement module/kernel build.
6. Revoke the previously exposed GitHub personal access token in GitHub settings; this remains a user action.

## Final disposition
The source-provenance search is complete for the currently accessible device workspace, archives, and public Motorola GitHub metadata. The technical project is **not complete**: exact dependencies, reproducible build, firmware TX acceptance, and RF injection validation remain unproven. No speculative TX patch, module replacement, firmware change, partition write, or reboot was performed. Current Wi-Fi runtime configuration was not changed.

This is a stop condition, not a claim that the hardware cannot support injection. Further progress requires one of the original Motorola build artifacts listed above.
