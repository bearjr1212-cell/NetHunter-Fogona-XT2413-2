# Installed WCN3990 datapath generation — 2026-12-13

## Result

**The inspected `qca_cld3_wlan.ko` is built with the legacy QCACLD OL TX/RX datapath, including the legacy non-standard TX implementation. It is not the host-common DP 3.0 raw-TX implementation previously reviewed.** Confidence: high for the inspected on-disk module artifact; live-loaded binary identity is not fully proven because its vermagic differs from the running kernel.

## Device/runtime evidence

- Running kernel: `5.15.167-android13-8-00004-gc45ba1d7a722-ab13116688`.
- Loaded module name: `wlan` (`/proc/modules`).
- Loaded module sysfs SCM version: `g1cf1a5c7cecc` (`/sys/module/wlan/scmversion`).
- Loaded module taint: `OE`.
- On-disk module: `/vendor_dlkm/lib/modules/qca_cld3_wlan.ko`, 20,637,336 bytes.
- On-disk SHA-256: `5b32ce0cad16707eab744993f0b61971272bed5d6697930fe88c875b9bd42320`.
- On-disk module version string: `2.0.9.21O +PANIC_ON_BUG; cld:I7979fa84af; cmn:Ic393d699a2; dev:wlan`.
- On-disk module `scmversion`: `g1cf1a5c7cecc`.
- On-disk `vermagic`: `5.15.185-12424-gae34a7a07628 SMP preempt mod_unload modversions aarch64`.

**Caveat:** the on-disk module's vermagic (`5.15.185...`) does not match the running kernel (`5.15.167...`). The loaded module's sysfs SCM version matches the on-disk module, but this alone does not prove the loaded image is byte-identical to that file. Do not claim exact loaded-binary identity until its build ID or exact loaded image is independently matched.

## Decisive ELF evidence in the on-disk module

The module is an AArch64 ELF relocatable object with a retained `.symtab`. `readelf -sW` finds these actual function symbols:

- `ol_tx_non_std_ll` — GLOBAL FUNC, size 636.
- `ol_tx_non_std` — LOCAL FUNC, size 208.
- `ol_tx_send_nonstd` — GLOBAL FUNC, size 140.
- `ol_tx_ll_fast` — GLOBAL FUNC, size 2672.
- `ol_txrx_get_mon_vdev_from_pdev` — GLOBAL FUNC, size 44.
- `cdp_tx_non_std` — LOCAL FUNC, size 192.

The ELF string table also contains QCACLD source paths for `core/dp/txrx/ol_txrx.c`, `core/dp/txrx/ol_rx.c`, `core/dp/txrx/ol_tx_send.c`, `core/dp/htt/htt_tx.c`, and `core/dp/htt/htt_monitor_rx.c`.

A symbol-table search finds no `dp_tx_non_std` or DP 3.0 `dp_tx_send` function. The `ol_tx_non_std_ll` and supporting OL symbols are direct evidence that the legacy OL non-standard TX implementation is linked into this module artifact. `dp_*` strings and monitor-ring names also occur in the file, but those names alone do not identify it as DP 3.0; the decisive TX function symbols and source paths are the OL implementation.

## Implication for injection work

The legacy OL raw-data TX path is the relevant implementation to investigate for this module artifact. The previously reviewed host-common DP 3.0 `dp_tx_non_std()` limitation is not the correct TX implementation to patch for this artifact.

This does **not** prove the firmware accepts arbitrary raw 802.11 frames, that monitor-vdev TX is valid, or that an OTA transmission works. The matching firmware API revision and descriptor contract are still missing. No patch was installed, no module was loaded/reloaded, and no RF test was performed.

## Reproduction commands

```sh
M=/vendor_dlkm/lib/modules/qca_cld3_wlan.ko
sha256sum "$M"
modinfo "$M" | grep -E '^(vermagic|scmversion|description|depends):'
readelf -sW "$M" | grep -E 'ol_tx_non_std_ll|ol_tx_non_std|ol_tx_send_nonstd|ol_txrx_get_mon_vdev_from_pdev|dp_tx_non_std|dp_tx_send'
cat /sys/module/wlan/scmversion
uname -r
```
