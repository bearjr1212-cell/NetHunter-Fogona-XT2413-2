# ABI recovery addendum — 2026-12-14

## Additional live kernel artifacts

Captured directly from the running device:
- `kheaders.tar.xz`: `/sys/kernel/kheaders.tar.xz` (3.5 MiB)
- `vmlinux.btf`: `/sys/kernel/btf/vmlinux` (5.5 MiB)
- `generated/autoconf.h`
- `generated/compile.h`
- `generated/utsrelease.h`
- `wlan-module-versions.tsv`: decoded ELF `__versions` table from the installed and currently loaded WLAN module, 447 imported symbol CRC records plus header.

The generated `utsrelease.h`, `compile.h`, and `autoconf.h` independently confirm the live kernel release, build timestamp, build host, and Clang 14.0.7 toolchain reported by `/proc/version`.

## Configuration discrepancy resolved

`include/generated/autoconf.h` from the live kernel headers confirms `CONFIG_CFG80211` is absent, consistent with `/proc/config.gz`. It also confirms `CONFIG_WLAN=1`, `CONFIG_MODULES=1`, `CONFIG_MODVERSIONS=1`, `CONFIG_LTO_CLANG=1`, and `CONFIG_CFI_CLANG=1`.

This does not mean cfg80211 is unavailable at runtime: a separate `cfg80211` module is loaded. Its loaded sysfs GNU build ID is `9d6b027b42387963ad301dd35c922ad4d75ec624`, matching the installed `/vendor_dlkm/lib/modules/cfg80211.ko` ELF build ID. Its disk vermagic is `5.15.185-12424-gae34a7a07628-ab SMP preempt mod_unload modversions aarch64`.

The loaded WLAN module build ID remains `fd9e1b6b53f19050e9e4c362b5fa881d663ebe7d`, matching the installed `qca_cld3_wlan.ko` file. Both installed external WLAN modules report 5.15.185 vermagic while the running kernel is 5.15.167. The loaded/on-disk build ID match identifies the image, but does not explain how it was accepted by the running kernel. Do not infer that the vermagic discrepancy is harmless.

## Imported symbol CRCs

The `wlan-module-versions.tsv` file is decoded from the module's ELF `__versions` section. It contains 447 records, including `module_layout` CRC `0x000000000222dd63` and imported ICNSS/cfg80211 symbols.

This is the module's required imported-symbol CRC table, not the kernel's exported CRC table. No matching `Module.symvers` or `vmlinux.symvers` was found. Therefore a definitive CRC comparison is still impossible.

## ABI interpretation

The live BTF file supplies kernel type metadata and can support structural type comparisons. BTF is not a substitute for `Module.symvers`: it does not provide the complete exported-symbol CRC map needed to prove MODVERSIONS compatibility.

The live kheaders archive provides the generated headers and kernel source headers, but does not contain `Module.symvers` or a prepared full output tree. These artifacts improve source/configuration reconstruction but do not alone make an installable ABI-compatible module build possible.

## Next required evidence

1. Original `-1-14` vendor kernel source/build manifest and exact config fragment order/variant.
2. Matching kernel `Module.symvers` (or exact prepared output tree) for the running kernel.
3. Exact vendor source and build metadata for the WLAN/ICNSS module family, especially given its 5.15.185 vermagic against a 5.15.167 running kernel.
4. Matching FW-API and host-common revisions for any QCACLD diagnostic changes.

No module was installed, unloaded, or reloaded. No kernel/firmware/radio setting was changed, and no RF transmission was performed.

## Module-load acceptance anomaly

The live config has `CONFIG_MODVERSIONS=y`, but `# CONFIG_MODULE_FORCE_LOAD is not set`. The currently loaded `wlan` and `cfg80211` modules both have 5.15.185 vermagic while the running kernel is 5.15.167. Both loaded module images match their installed files by GNU build ID. This confirms image identity but leaves the load-acceptance path unexplained. The captured dmesg window did not retain the original module insertion/verification messages, and no init script reference establishing a force-load flag was found in the checked locations. Do not assume forced loading, ignored version checks, or CRC compatibility without the original load-time evidence.

The WLAN module's `__versions` section contains 447 imported symbol CRC records. Its `module_layout` CRC is `0x000000000222dd63`. The kernel's matching exported CRC is still unavailable, so the module's acceptance cannot be explained from current evidence. `CONFIG_MODULE_FORCE_LOAD` is disabled in the live config; this makes obtaining the original module-loader logs, vendor init/first-stage loader implementation, and exact module packaging/build metadata especially important.
