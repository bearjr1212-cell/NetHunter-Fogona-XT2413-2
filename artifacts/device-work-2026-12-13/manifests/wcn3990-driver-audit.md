# Fogona internal Wi-Fi driver audit

Device: Motorola moto g play (2024), Fogona XT2413-2.
Internal radio: Qualcomm WCN3990, confirmed by `qcom,wcn3990` in the active-slot vendor_boot device-tree strings.

Loaded stack:
- `qca_cld3_wlan.ko` — Qualcomm QCACLD 3.0 host driver (20 MiB vendor module).
- `icnss2.ko` — Qualcomm ICNSS2 platform/connectivity driver.
- `cfg80211.ko` — Qualcomm/vendor wireless configuration layer.
- `wlan_firmware_service.ko`, `cnss_prealloc.ko`, `cnss_nl.ko`, `cnss_utils.ko` — support modules.

The currently loaded/vendor modules are supplied from `/vendor_dlkm/lib/modules`. The kernel source checkout does not contain `drivers/staging/qcacld-3.0` or the corresponding `qca-wifi-host-cmn` and `wlan-fw-api` source trees. The proprietary vendor module itself is not a patchable source tree.

The module embeds its build path under `vendor/qcom/opensource/wlan/qcacld-3.0` and reports Android Clang 14.0.7, revision r450784e. The current Termux environment has native AArch64 Clang 21.1.8; the Termux stable repository currently offers that version, not 14.0.7. AOSP's r450784e prebuilts are host linux-x86, not native Android/AArch64 binaries.

Module protection config:
- `CONFIG_MODULE_SIG_PROTECT=y`
- `CONFIG_MODULE_SIG_ALL=y`
- `CONFIG_MODULE_SIG_FORCE` unset.

With Android GKI module protection enabled, unsigned modules are not automatically rejected solely for lacking a signature, but they are rejected if they access protected GKI symbols or export protected/duplicate symbols. This is enforced in `kernel/module.c` (`gki_is_module_protected_symbol()` and `gki_is_module_exported_symbol()`). The full protected/export symbol lists and the target kernel's exact signing/KMI provenance still need validation before any replacement module is considered loadable.

Board firmware/calibration files were copied byte-for-byte from `/vendor/firmware_mnt/image` to `device-backup/wifi-firmware/` and SHA-256 hashed. Active firmware was not modified:
- `bdwlan_fogona_ipa.bin`
- `bdwlan_fogona_epa.bin`
- `wlanmdsp.mbn`
- `regdb.bin`

Important: the `bdwlan_*` files are board-specific calibration/configuration data, not generic firmware to edit or substitute. Keep the original copies intact. Do not flash or overwrite them as part of a host-driver patch.

Patch readiness:
- The correct driver target is QCACLD 3.0 for WCN3990, not ath9k/mt76/rtl8xxxu and not a USB adapter driver.
- No source patch has been applied to the active driver or radio firmware.
- Need a source revision matching the module's firmware ABI, kernel headers, and QCA host-common/fw-api dependencies before modifying or building `qca_cld3_wlan.ko`.
- The public Motorola QCACLD repository currently presents a `nougat-7.1.1-release-nash` branch, which is not established as the source revision used by this Android 14 device; do not use it as a drop-in replacement.

Runtime checks:
- `wlan0` is attached under `/sys/devices/platform/soc/c800000.qcom,icnss/` and exposes `/sys/devices/platform/soc/c800000.qcom,icnss/ieee80211/phy0`.
- The proprietary driver binary contains `hdd_enable_monitor_mode`, `hdd_disable_monitor_mode`, and `WMI_PDEV_FRAME_INJECT_CMDID` strings, so monitor-mode and management-frame injection code paths exist in this driver build.
- The binary also contains `Adding monitor interface not supported` and `just support mgmt frame` diagnostics. Therefore this is not proof of arbitrary raw data-frame injection or a working separate `wlan0mon` interface. Actual runtime capability remains unverified; no interface mode was changed.
- `iw`, `airmon-ng`, `aireplay-ng`, and `airodump-ng` are not currently installed in the Termux/root PATH, so no monitor-mode or injection test was run.
