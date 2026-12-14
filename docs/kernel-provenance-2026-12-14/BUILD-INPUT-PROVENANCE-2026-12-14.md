# Kernel build-input provenance — 2026-12-14

## Device evidence

Device: moto g play (2024), Fogona / XT2413-2
Android build: U1TFS34.100-35-14-1-14
Kernel release: 5.15.167-android13-8-00004-gc45ba1d7a722-ab13116688
Android Common Kernel base commit: c45ba1d7a722df9b2fd64bd066ce3795245d725d
ACK tag: android13-5.15-2024-11_r6
Kernel build timestamp: 2025-02-24 23:11:03 UTC
Compiler: Android Clang 14.0.7 (r450784e)
Linker: LLD 14.0.7
Kernel GNU build ID: 8ddf9b354bca5c628837a078ef62dcbc1c0f0c35

The live config is `proc-config.gz`; its SHA-256 is recorded in `SHA256SUMS`.
The loaded WLAN module's sysfs GNU build ID matched the GNU build ID of
/vendor_dlkm/lib/modules/qca_cld3_wlan.ko. This identifies that on-disk file as
the loaded module image. Its own vermagic reports 5.15.185-12424-gae34a7a07628,
which differs from the running 5.15.167 kernel release. Do not reload it.

## Public Motorola source availability

GitHub branch search for `u1tfs34.100-35-14` in
MotorolaMobilityLLC/kernel-msm returned only:
- android-14-release-u1tfs34.100-35-14-1-2
- android-14-release-u1tfs34.100-35-14-1-21

No `-1-14` branch was returned. Motorola source request #751 is for -1-2;
request #881 is for -1-21. Therefore the `-1-2` source is a candidate baseline,
not the exact `-1-14` source. No original `-1-14` CI artifact or build manifest
has been recovered in this pass.

## Reconstructed -1-2 config recipe (candidate only)

Source branch commit: 27137600953280abe97f7ee5632ae17ffbfdd7a7

`build.config.msm.bengal`:
- sources ACK build.config.common and build.config.aarch64
- sets MSM_ARCH=bengal
- VARIANTS=(consolidate gki)
- defaults VARIANT=consolidate when unset
- sources build.config.msm.common, build.config.msm.gki, build.config.moto

`build.config.msm.gki`:
- DEFCONFIG=gki_defconfig
- applies arch/arm64/configs/vendor/bengal_GKI.config
- for consolidate (non-factory): applies common/arch/arm64/configs/consolidate.fragment
- then applies arch/arm64/configs/vendor/bengal_consolidate.config

`build.config.moto` for non-MSI products:
- applies moto-bengal.config if present
- applies moto-bengal-fogona.config if present
- for consolidate also applies debug-bengal.config if present
- `moto-bengal-gki.config` is only used for the gki variant

For a `fogona_user` product and default consolidate variant, the candidate
ordered fragment chain is:
1. gki_defconfig
2. vendor/bengal_GKI.config
3. common/arch/arm64/configs/consolidate.fragment
4. vendor/bengal_consolidate.config
5. vendor/ext_config/moto-bengal.config (if present)
6. vendor/ext_config/moto-bengal-fogona.config
7. vendor/ext_config/debug-bengal.config (if present)

This is conditional on the product/variant values and existence of each file.
The exact product string and variant used for -1-14 are not available.

Important mismatch: the published -1-2 `bengal_GKI.config` sets
CONFIG_CFG80211=m, while the live /proc/config.gz says CONFIG_CFG80211 is not
set. The Fogona fragment does not override CFG80211. The -1-2 recipe therefore
does not reproduce the live config as-is. Do not silently edit the fragment to
force a match; establish the missing source/build provenance first.

## ABI / symbol-version comparison status

The installed/loaded qca_cld3_wlan.ko contains an ELF `__versions` section,
including a module_layout CRC. The module has been identified by matching its
loaded sysfs build ID to the installed file's GNU build ID.

No `Module.symvers`, `vmlinux.symvers`, matching `vmlinux`, or prepared kernel
output tree was found on the device filesystem in the checked locations.
`/sys/kernel/kheaders.tar.xz` and `/sys/kernel/btf/vmlinux` are present, but the
available device shell lacks `xz`, so the kheaders archive could not be listed
or extracted. BTF is type metadata, not a replacement for Module.symvers.
`/proc/kallsyms` exposes symbol names but not CRC values (addresses are zero).

Consequently, actual kernel-export CRCs cannot yet be compared with the module's
`__versions` CRC table. The module's vermagic mismatch is not resolved by the
build-ID match; these are different identity checks.

## Build readiness

Not ready for a kernel or WLAN module build intended for installation. The
public -1-2 tree can support source-level investigation and an isolated,
non-installing config experiment, but a meaningful ABI-compatible diagnostic
build still requires the exact -1-14 vendor source/build inputs and matching
Module.symvers/vmlinux or equivalent kernel build outputs. No device module,
kernel, firmware, or radio state was changed; no RF transmission was performed.

## Confirmed optional Motorola fragments and remaining ACK input

The following optional Motorola fragments do exist in the -1-2 branch and are included by the consolidate recipe for a non-MSI Fogona product:
- vendor/ext_config/moto-bengal.config (SHA: f7f67f1ed3705b122d8e2b044cafc71447897885), sets CONFIG_MMI_DEVICE_DTBS=y
- vendor/ext_config/moto-bengal-fogona.config (SHA: a9dc997944568cdc3852958f57fe864229f0452a)
- vendor/ext_config/debug-bengal.config (SHA: bcb15f5dc8acb9b4c1156089d4f7e2f312e313b5), sets CONFIG_SUSPEND_DEBUG=m

The common/arch/arm64/configs/consolidate.fragment input is not stored in the Motorola kernel-msm repository tree. It belongs to the separate ACK common checkout referenced by the build script. The running kernel's ACK base commit is known, but the original multi-repository manifest/checkout state for the Motorola build is not recovered. Thus the exact consolidate fragment bytes and all cross-repository build inputs remain unverified.

The published -1-2 gki_defconfig contains MODVERSIONS, LTO/CFI and module settings consistent with several live high-level settings, but that is not a full config match. The live CFG80211 discrepancy remains decisive.
