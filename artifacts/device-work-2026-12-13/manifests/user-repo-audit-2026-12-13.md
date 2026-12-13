# NetHunter-Fogona-XT2413-2 repository audit
Date: 2026-12-13
Repository: https://github.com/bearjr1212-cell/NetHunter-Fogona-XT2413-2
Default branch: main
Audited commit: d610018448f25641bbcc61ee74c0e851e5bc05d6
Archive SHA-256: e242bfb10da7d224d27399af66320e8a0488ec3ea04499adf671aef76fdb2570

## Device baseline
Motorola Fogona XT2413-2, Android 14, running 5.15.167-android13-8-00004-gc45ba1d7a722-ab13116688, active slot _b.

## Critical findings
1. `.kilo/kilo.jsonc` contains a GitHub personal access token in plaintext in this public repository. Treat it as compromised; revoke immediately. Remove it from tracked files and Git history after preserving necessary audit evidence. The token value is intentionally not copied into this report.
2. `scripts/patch-and-build-local.sh` defaults to source directory `kernel-msm-MMI-U1TFS34.100-35-14-1-21`, and requires kernelrelease 5.15.185. The target phone currently runs 5.15.167. Do not flash any output from this script to the current phone without a deliberate source/KMI transition and full validation.
3. All three checked-in boot images embed `Linux version 5.15.185-MMI-U1TFS34.100-35-14-1-21`, built with Android clang 14.0.7 (r450784e). They are not matching-release images for the currently running 5.15.167 device.

## Artifacts and hashes
- boot-nethunter-kernel-only.img: c9321a3baf76bedd6f60e88886539a04964ca711af484dbb111506483b02d127
- boot-nethunter-v0.img: 6cced0e09796d8e2b8acd54f7fe66e5688c1af75b11b2dda11434c8b355f33ec
- boot-nethunter.img: 9fca071d139555e7fd3ddfe1c6b52c83aafbf7d0c238061d096252f5f8273583
- unpacked/kernel: 10850af963dde7854581c083d388d08e04339967a2a6a47f5a7fae98e21ffa53
- unpacked/ramdisk: 81728cbed0d2b6497696491ad07bfc94a746c43230e38821a27aafb9c0b64924

## Configuration observations
- `downloaded-web/config/stock-fogona.config` is a 5.15 GKI baseline and includes BPF, IKCONFIG, modules, MODVERSIONS, Netfilter, WireGuard, TUN, HIDRAW, and USB configfs HID.
- Stock config explicitly has `# CONFIG_CFG80211 is not set`; the NetHunter fragment does not explicitly enable `CONFIG_CFG80211` or `CONFIG_MAC80211`, only CFG80211_WEXT and MAC80211_MESH. Validate dependencies and whether Qualcomm WLAN remains vendor-provided before relying on monitor-mode claims.
- Fragment contains `CONFIG_hlcan=m`, which is suspiciously lower-case and likely a typo; verify against source Kconfig before merging.
- `CONFIG_CFI_PERMISSIVE=y`, many legacy USB/WLAN/SDR/CAN drivers, and built-in NFS server should be validated against the exact kernel tree, GKI policy, memory/storage limits, and module ABI. Do not blindly force every option built-in.
- Build script disables LTO and stack protector with KCFLAGS and says this is to avoid OOM/link issues. These are security/integrity-affecting build changes and should not be accepted without evidence; preserve platform hardening unless a specific supported build failure requires a documented change.

## Decision
Repository is useful project work and contains a candidate NetHunter config and prebuilt artifacts, but the checked-in images target 5.15.185, not the device's 5.15.167 running release. No image is approved for installation. No device partitions were written and no reboot occurred.

## Extended KMI validation
All 235 installed vendor_dlkm modules were parsed for their `__versions` entries and compared against the candidate source's `android/abi_gki_aarch64.xml`:
- 12,475 GKI-listed symbol CRC references matched.
- 0 mismatches among GKI-listed symbol references.
- 1,453 symbol references were not listed in the GKI ABI XML and are not counted as validated.
This substantially strengthens the candidate's compatibility case, but does not fully validate vendor-only symbol providers or prove the source snapshot is the exact `-1-14` build.

## Reconciled config/build handoff
A second clean merge and `olddefconfig` completed successfully using the new `config/nethunter-fogona-aosp-gki.config.fragment`. The resulting release was exactly `5.15.167-android13-8-00004-gc45ba1d7a722-ab13116688` when the device's captured LOCALVERSION suffix was supplied. The new Linux-host build script is `scripts/build-nethunter-aosp-gki.sh`.

## Live configuration correction
The repo's `downloaded-web/config/stock-fogona.config` differs from the phone's captured running config in 12 symbols. The build script was corrected to use the actual running config captured from `/proc/config.gz`, copied to `config/stock-fogona-running.config`. A clean merge with Motorola `bengal_GKI.config`, Fogona device fragment, and the reconciled NetHunter fragment completed. The resolved fragment has zero requested-vs-resolved mismatches, and `kernelrelease` exactly matches the device's exported `UTS_RELEASE`.
