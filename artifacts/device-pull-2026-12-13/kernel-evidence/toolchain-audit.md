# Fogona kernel toolchain audit

Running kernel build metadata (from `/proc/version`): Android Clang 14.0.7, based on r450784e; LLD 14.0.7.

Termux native host: AArch64 Android. Installed compiler is Clang 21.1.8-3; `pkg search clang` confirms the stable Termux repository offers Clang 21.1.8, not Clang 14.0.7.

AOSP's `clang-r450784e` prebuilt is published in `platform/prebuilts/clang/host/linux-x86`; this is an x86_64 Linux host toolchain and cannot execute natively on this AArch64 Android host. Do not install it over the current compiler or assume it is usable in Termux.

Exact matching native Clang 14.0.7 has not been obtained. Do not claim a matching compiler is installed. A Clang 21 build may be explored only as a separately marked compatibility experiment after source/KMI checks; it is not a matching-toolchain build.

The current device's actual `/proc/version` string confirms the original kernel was built with Android Clang 14.0.7 / LLD 14.0.7. The same compiler identity is embedded in `qca_cld3_wlan.ko`'s strings. Termux `pkg search clang` currently returns only Clang 21.1.8-3 for AArch64; no native Clang 14 package is available from the configured stable repository.
