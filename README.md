# NetHunter-Fogona-XT2413-2

## Windows 11 / Shadow PC build

Build inside Ubuntu on WSL2. From an elevated PowerShell window in this repository:

1. Run: Set-ExecutionPolicy -Scope Process Bypass; .\windows\Install-FogonaBuildEnvironment.ps1
2. Launch Ubuntu 22.04 once from the Start Menu and create its Linux user.
3. Return to PowerShell in this repository and run: Set-ExecutionPolicy -Scope Process Bypass; .\windows\Build-Fogona.ps1 -Jobs 4 -AllowUnverifiedSource

Use -Jobs 2 if the Shadow instance has limited RAM. The build needs at least 8 GiB RAM and 20 GiB free disk. The Windows build script blocks by default because the exact installed -1-14 source manifest is still missing; `-AllowUnverifiedSource` is an explicit opt-in to build the public -1-2 research candidate. Outputs are written to dist/ and are visible from Windows.

Source caveat: Motorola's exact Android 14 -1-14 source tag was not found in the public tag list. The selected -1-2 tag is the closest published 5.15.167 candidate, not a proven exact source snapshot. Review BUILD-STATUS.md before using the output.

The build scripts replace the kernel in the repository's existing Fogona boot template and package `boot-nethunter-<release>.img` for `fastboot flash boot` testing. They do not flash partitions or reboot the phone. Monitor mode and injection are not guaranteed by config options alone; chipset, firmware and driver support must be validated separately.

## Build inputs and limitations

See [BUILD-MANIFEST.md](BUILD-MANIFEST.md) for the pinned source commit, compiler source, archive checksum, build commands, and unresolved dependencies. The build is a kernel-candidate build only. It does not compile the external QCACLD WLAN module because the exact `qca-wifi-host-cmn` and `fw-api` revisions are still missing, and it does not establish WCN3990 packet injection support.
