# Fogona AOSP GKI kernel source and build audit
Date: 2026-12-13

## Target
- Device: Motorola moto g play (2024), fogona, XT2413-2
- SoC: Qualcomm SM6225 / Bengal
- Android: 14
- Installed build: U1TFS34.100-35-14-1-14
- Running kernel: 5.15.167-android13-8-00004-gc45ba1d7a722-ab13116688
- Active slot: _b
- Root: Magisk; SELinux enforcing

## Source candidate
- Official repository: https://github.com/MotorolaMobilityLLC/kernel-msm
- Published tag candidate: MMI-U1TFS34.100-35-14-1-2
- Tag commit: 27137600953280abe97f7ee5632ae17ffbfdd7a7
- Tag parent: 40784ebf097d5eafbf618be3846c3e50b5ed9ff5
- Source branch family: android13-5.15
- Makefile version: 5.15.167 (matches running kernel base)
- Source includes arch/arm64/configs/vendor/ext_config/moto-bengal-fogona.config
- Exact -1-14 tag not found; -1-2 is a compatible source candidate, not proven byte-for-byte source for installed build -1-14.
- Later -1-21 source is 5.15.185 and is not the chosen baseline.

## Download integrity
- Archive: src/motorola-u1tfs34-1-2/source.tar.gz
- Size: 194 MiB
- SHA256: 0fe92730a9aa62392de50df964da2469b899f15bdfb39bccbe6f4e3cb91df57f
- Extracted source: src/motorola-u1tfs34-1-2/tree (about 1.3 GiB)

## Live configuration comparison
- Live config captured from /proc/config.gz: device-backup/running.config
- SHA256: ecb59df62ec292d7ab405a2ab481eeb6ce496db473d00edc4ee1f8d6d1e7cc73
- Source base GKI config: out/config-base/.config
- SHA256: 85f6cef694b9567994b5ed17c91b4bbee5bf5412076980f55c6d7258d3c607d1
- Base gki_defconfig vs live config: 22 symbol differences, largely compiler/build metadata.
- Applying Bengal vendor fragments to the kernel config produced 300 differences. Do not blindly apply these fragments to the core GKI image; keep the live GKI config as the core baseline and handle vendor module configuration separately.
- Config seeded from live kernel and normalized with olddefconfig: out/config-device/.config (prepare did not complete).

## KMI / vendor module checks
- Source KMI generation: 8
- Source ABI definition: android/abi_gki_aarch64.xml
- Source ABI XML contains 8,383 exported symbol entries with CRC values.
- Installed cfg80211.ko: 191 imported symbols compared against source ABI XML; 191/191 matched, 0 mismatches.
- Installed qca_cld3_wlan.ko: 366 imported symbols present in source ABI XML; 366/366 matched, 0 mismatches.
- Both modules embed vermagic 5.15.185, while running kernel is 5.15.167. CRC matches support GKI KMI compatibility for the checked imports; this does not prove all vendor-only symbol dependencies.
- Exported kheaders archive contains generated headers/config but no Module.symvers.
- No __crc_* symbols are exposed in /proc/kallsyms, so live kernel CRCs cannot be directly harvested there.

## NetHunter-relevant device facts
Live config already enables:
- CONFIG_BPF=y
- CONFIG_BPF_SYSCALL=y
- CONFIG_NETFILTER=y
- CONFIG_TUN=y
- CONFIG_HID=y
- CONFIG_HIDRAW=y
- CONFIG_USB_CONFIGFS_F_HID=y
- CONFIG_KPROBES=y
- CONFIG_FTRACE=y
- CONFIG_MODULES=y
- CONFIG_MODVERSIONS=y
- CONFIG_WIREGUARD=y
- CONFIG_USB_CONFIGFS=y

Wi-Fi:
- Installed vendor modules include cfg80211.ko, icnss2.ko, qca_cld3_wlan.ko.
- MAC80211 is not enabled in the live kernel config.
- The Qualcomm WLAN driver is vendor-specific; monitor mode/injection cannot be assumed from cfg80211 or NL80211 testmode alone. Firmware and driver capability testing is required.

## Toolchain and build-host findings
- Motorola build config pins CLANG_VERSION=r450784e, Clang 14.0.7.
- Termux currently has Clang/LLD 21.1.8; not the pinned compiler.
- Native Termux can compile Kconfig host tools after a host compatibility define: HOSTCFLAGS=-Dbcmp=memcmp.
- TMPDIR must be set to /data/data/com.termux/files/usr/tmp because /data/local is not writable to the Termux UID.
- gki_defconfig generation succeeds.
- DTC and genksyms host tools compile.
- make prepare stops at scripts/selinux/genheaders/genheaders because Android/Bionic host headers collide with the kernel ARM64 UAPI headers (pthread_types.h errors and missing asm/rwonce.h). This is a build-host environment failure, not a kernel source compile failure.
- No full kernel build has started.
- Device RAM is about 3.7 GiB total; keep build jobs at 1 if building locally.
- No partition writes, flashing, splash changes, or reboot performed.

## Current decision
- Compatible source candidate and KMI evidence are strong enough to proceed with build preparation.
- Full build is blocked by lack of a Linux host userspace/toolchain matching the source build environment.
- Next safe route: use a Linux ARM64/x86_64 build environment (e.g. Debian proot on-device or external Linux host), then build with a compatible Clang 14 toolchain and verify Module.symvers/KMI, DTBs, boot image layout, and recovery path before any flash.
- FLASH_ALLOWED=no
- REBOOT_ALLOWED=no

## 2026-12-13 build-host follow-up
- KMI CRC comparison was performed by extracting each module __versions section and matching its imported symbol CRC against android/abi_gki_aarch64.xml.
- cfg80211: 191/191 matching GKI ABI imports.
- qca_cld3_wlan: 366/366 matching GKI ABI imports.
- A device-seeded config was created at out/config-device/.config from /proc/config.gz and normalized with olddefconfig.
- make prepare successfully compiled DTC and genksyms, then failed at scripts/selinux/genheaders due to Termux/Bionic host header conflicts. This is not a kernel C compilation failure.
- Installed Termux packages proot, libtalloc, and proot-distro from official repository packages after SHA256 verification.
- proot-distro rootfs install failed because Python resolver cannot resolve Docker Registry hostnames. Direct curl with --resolve works, but proot-distro uses Python urllib and cannot use that workaround automatically.
- Debian/Ubuntu Linux userspace is therefore not installed yet.
