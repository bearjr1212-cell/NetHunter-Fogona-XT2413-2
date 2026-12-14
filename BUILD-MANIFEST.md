# Fogona NetHunter build manifest

This repository contains a reproducible **kernel candidate build** for the Motorola moto g play (2024), Fogona / XT2413-2. It does not yet contain a reproducible build of the proprietary/vendor QCACLD WLAN module or a validated WCN3990 injection implementation.

## Target captured from the device

- Android build: `U1TFS34.100-35-14-1-14`
- Kernel release: `5.15.167-android13-8-00004-gc45ba1d7a722-ab13116688`
- Architecture: `arm64`
- Kernel configuration base: `config/stock-fogona-running.config`
- NetHunter fragment: `config/nethunter-fogona-aosp-gki.config.fragment`

## Pinned public kernel candidate

- Repository: `https://github.com/MotorolaMobilityLLC/kernel-msm.git`
- Tag: `MMI-U1TFS34.100-35-14-1-2`
- Commit: `27137600953280abe97f7ee5632ae17ffbfdd7a7`
- Kernel line: Linux 5.15.167
- This is a **candidate**, not the exact installed `-1-14` source snapshot. The build launcher now verifies this commit and refuses a different checkout.
- Source archive release: `https://github.com/bearjr1212-cell/NetHunter-Fogona-XT2413-2/releases/tag/fogona-source-extract-2026-12-13`
- Archive SHA-256: `0fe92730a9aa62392de50df964da2469b899f15bdfb39bccbe6f4e3cb91df57f`

## Toolchain

- AOSP Clang `r450784e` (expected Clang 14.0.7)
- Prebuilt repository: `https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86`
- Bootstrap/CI fetch the `clang-r450784d` tarball from AOSP tag `android-13.0.0_r84` (the `e` iteration was never published upstream; same LLVM 14.0.7 build 450784) and check the version string for `r450784` before building. The WLAN driver repos (qcacld-3.0/cmn/fw-api/platform) are assembled under `drivers/staging/` by the CI workflow and bootstrap script, since kernel-msm does not carry qcacld in-tree.
- Host: x86_64 Ubuntu 22.04 under WSL2
- Minimum build resources enforced by the build script: 8 GiB RAM and 20 GiB free disk

## Build entry points

- Windows setup: `windows/Install-FogonaBuildEnvironment.ps1`
- Windows build: `windows/Build-Fogona.ps1`
- Linux bootstrap: `scripts/wsl-bootstrap-and-build.sh`
- Kernel build: `scripts/build-nethunter-aosp-gki.sh`

The Windows launcher requires the explicit `-AllowUnverifiedSource` switch because the exact installed `-1-14` source and dependency manifest have not been recovered.

## Known missing inputs / build boundary

The following are not recovered and must not be guessed:

1. Original Motorola `.repo/manifest.xml` / `repo manifest -r` for build `U1TFS34.100-35-14-1-14`.
2. Exact `qca-wifi-host-cmn` Git commit matching module fingerprint `cmn:Ic393d699a2`.
3. Exact `vendor-qcom-opensource-wlan-fw-api` revision.
4. Matching source dependency lock/CI checkout metadata.
5. Exact proprietary firmware TX capability contract and verified WCN3990 raw monitor TX support.

The extracted QCACLD archive is retained under `artifacts/device-work-2026-12-13/source-archives/`, but its `cmn` and `api` symlinks point to absent sibling repositories. Therefore the present build scripts build the kernel and its in-tree modules; they do **not** claim to build the external QCACLD WLAN module, prove packet injection, or produce a flashable boot image.

## Output and safety

The build writes `dist/` with `Image.gz`, `Image.lz4`, resolved `.config`, installed in-tree modules, SHA-256 manifest, and a tarball. It does not assemble a boot image, flash partitions, or reboot a device.
