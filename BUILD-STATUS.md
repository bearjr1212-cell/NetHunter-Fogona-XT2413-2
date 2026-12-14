# Fogona NetHunter AOSP GKI build status

## Target device
- Motorola moto g play (2024), Fogona, XT2413-2
- Android 14 build `U1TFS34.100-35-14-1-14`
- Running kernel release: `5.15.167-android13-8-00004-gc45ba1d7a722-ab13116688`
- Active slot: `_b`

## Source decision
- Current candidate: Motorola `MMI-U1TFS34.100-35-14-1-2`, kernel 5.15.167.
- The public Motorola `-1-21` source and boot images target 5.15.185 and are not selected for this 5.15.167 build.
- The `-1-2` source is the closest published source candidate found. Exact `-1-14` source tag was not published in the checked Motorola tag list, so the source snapshot remains a candidate rather than an exact proven match.

## KMI audit
- Compared all 235 installed `/vendor_dlkm` modules against `android/abi_gki_aarch64.xml` from the candidate source.
- 12,475 GKI-listed symbol CRC references matched.
- 0 GKI-listed symbol CRC mismatches.
- 1,453 references were not in the GKI ABI XML; these require vendor-symbol/provider context and are not counted as matches.
- This is strong compatibility evidence, not a complete proof of every vendor-specific dependency.

## Reconciled configuration
- New fragment: `config/nethunter-fogona-aosp-gki.config.fragment`.
- Keeps CFI, LTO, MODVERSIONS, module support, and the existing Fogona/Bengal baseline.
- Enables the WLAN parent and mac80211; USB Wi-Fi drivers resolve as modules where required by cfg80211 dependencies.
- Keeps USB configfs HID/RNDIS/ECM/mass storage, USB monitoring/serial, TUN, WireGuard, BPF, Netfilter/IP sets, CAN, and selected SDR drivers.
- Removes `CONFIG_CFI_PERMISSIVE`, the invalid `CONFIG_hlcan` spelling, unsupported/disabled NFS/CIFS/DVB entries, and the custom `-nethunter-fogona` localversion that would break the exact device release string.
- Resolved config validates to kernelrelease `5.15.167-android13-8-00004-gc45ba1d7a722-ab13116688`.

## Build gate
- The source pins AOSP Clang `r450784e` (Clang 14.0.7).
- The phone currently has Termux Clang 21.1.8 targeting Android arm64; it is not the pinned compiler.
- The phone has about 3.7 GiB total RAM and less than 1 GiB available at last inspection; no full kernel build has been attempted.
- Build script requires x86_64 Linux, pinned Clang r450784e, at least 8 GiB RAM, and 20 GiB free storage.

## Safety
- No kernel build completed.
- No boot image has been installed or flashed.
- No partition writes or reboot have occurred.
- Stock boot, vendor_boot, init_boot, dtbo and vbmeta backups remain in the workspace.

## Build handoff
- `scripts/build-nethunter-aosp-gki.sh` is a prepared Linux-host build script.
- It enforces x86_64 Linux, Clang r450784e, at least 8 GiB RAM, 20 GiB free disk, and exact device kernelrelease.
- It preserves CFI/LTO and MODVERSIONS, builds compressed kernel images plus modules, and creates a checksummed archive.
- It packages a candidate `boot-nethunter-<release>.img` by replacing the kernel in the existing Fogona boot template. It does not write partitions or reboot; the boot/vendor_boot/init_boot layout and candidate kernel still require device validation.

## Exact live-config validation
- Compared the repository's downloaded stock config against the phone's `/proc/config.gz` export: 12 symbol differences across approximately 5,550 symbols.
- The build handoff now uses the captured live config at `config/stock-fogona-running.config` as the base, not the older downloaded config.
- Re-ran clean Motorola Bengal + Fogona + NetHunter fragment merge and `olddefconfig` against the live config.
- The reconciled fragment has zero requested-vs-resolved mismatches.
- The resulting `kernelrelease` exactly matches the captured `UTS_RELEASE`: `5.15.167-android13-8-00004-gc45ba1d7a722-ab13116688`.
