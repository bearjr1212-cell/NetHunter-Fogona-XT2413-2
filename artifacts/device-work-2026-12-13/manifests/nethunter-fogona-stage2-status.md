# Stage 2 — Fogona NetHunter kernel configuration

Status: configuration candidate generated and reviewed; not compiled or installed.

Device: Motorola moto g play (2024), Fogona XT2413-2, Android 14.
Kernel baseline: 5.15.167-android13-8-00004-gc45ba1d7a722-ab13116688.
Source candidate: Motorola U1TFS34.100-35-14-1-2 source tree; exact -1-14 source snapshot remains unconfirmed.

Primary artifacts:
- `manifests/nethunter-fogona-core.fragment`
- `manifests/nethunter-fogona-core-effective.config`
- `manifests/nethunter-fogona-core.sha256`
- `manifests/nethunter-core-resolution-audit.txt`
- `manifests/nethunter-fogona-core-review.md`

Configuration decisions:
- Started from the device-matched `out/config-device/.config`, not the broad Motorola vendor fragments that changed hundreds of live settings.
- Added cfg80211/mac80211 and external USB Wi-Fi driver families as modules.
- Added USB RNDIS gadget, USB monitor, USB serial, QMI/MBIM and RNDIS host support.
- Added USB Bluetooth adapter and virtual HCI support.
- Added user/PID namespaces, selected IP sets/netfilter extensions, and CAN adapter/protocol modules.
- Preserved stock USB HID gadget, ECM/NCM, mass-storage, TUN, WireGuard, BPF, and CAN core settings.

Validation:
- 69 fragment assignments; only two values are normalized by Kconfig because the Bluetooth chipset selectors are bools (they resolve to `y`).
- 104 effective config changes from the device baseline.
- Zero previously enabled baseline settings were disabled.
- External Wi-Fi driver families now resolve to module selections after enabling their Kconfig vendor families.

Not yet validated:
- Exact firmware source for `-1-14`.
- Clang r450784e toolchain installation.
- Missing `UNUSED_KSYMS_WHITELIST` path reconstruction.
- GKI module protection / symbol access for newly built modules.
- cfg80211 vendor-module replacement and complete vendor-module CRC audit.
- External adapter firmware, monitor mode and injection on real hardware.
- USB gadget configfs userspace integration.

No kernel image was built. No partition writes, flashing, splash modifications, or reboot occurred.
