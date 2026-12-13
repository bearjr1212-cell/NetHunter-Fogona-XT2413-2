# WCN3990 injection research update — 2026-12-13

Target: Motorola moto g play 2024 / fogona / XT2413-2 / Android 14 U1TFS34.100-35-14-1-14.

## Runtime check
- wlan module: /vendor_dlkm/lib/modules/qca_cld3_wlan.ko
- module name: wlan
- module vermagic: 5.15.185-12424-gae34a7a07628 SMP preempt mod_unload modversions aarch64
- module scmversion: g1cf1a5c7cecc
- running kernel: 5.15.167-android13-8-00004-gc45ba1d7a722-ab13116688
- /sys/module/wlan/parameters/con_mode: 4
- wlan0 currently DOWN, radiotap link type
- no module replacement, firmware replacement, partition write, or reboot performed

## Source alignment
- Local Motorola QCACLD research tree is branch android-14-release-u1tf34.100-35-5-3-1, commit prefix ec0b37417c4c.
- This source tree is not proven to match the installed wlan module. Module scmversion g1cf1a5c7cecc does not match the available source commit prefix.
- The device's exact kernel build is U1TFS34.100-35-14-1-14. Public Motorola source evidence located so far confirms U1TFS34.100-35-14-1-2, not the exact installed build.
- Do not use a nearby source tag as a production build base without comparing the actual kernel config, symbol CRCs, module dependencies, and vendor source revisions.

## Code findings
- Reference QCACLD source already has a management TX helper, ol_txrx_mgmt_send_ext(), which allocates a management TX descriptor and sends through the datapath.
- The reference ol_txrx.c explicitly comments: "No Tx in monitor mode, otherwise results in target assert." This is a firmware stability guard, not a harmless missing feature flag.
- Normal HDD data TX path checks hdd_get_transmit_mac_addr(); if no allowed TX MAC is returned, it drops the packet.
- Community suggestions to directly route monitor ndo_start_xmit to ol_txrx_mgmt_send_ext() are not sufficient: they do not prove firmware accepts the vdev type, self-peer state, descriptor format, channel metadata, or rate control on WCN3990.
- A 2026 QCACLD report describes a hidden STA-vdev strategy to satisfy firmware management-TX vdev checks on a different Snapdragon 855 platform. This is research only and is not ported. A different WCN3990 report on ath10k also highlights firmware-specific monitor-vdev instability.

## Updated checklist
1. Device/build/SoC/module inventory — done.
2. Back up boot/vendor_boot/dtbo/init_boot/vbmeta and WLAN dependencies — done.
3. Confirm passive monitor RX on the vendor stack — previously verified with beacon and encrypted-data frames.
4. Recheck current monitor interface state — done; con_mode=4, wlan0 DOWN at this check.
5. Match exact Motorola kernel source for U1TFS34.100-35-14-1-14 — blocked / source release not yet located.
6. Match exact QCACLD + qca-wifi-host-cmn + fw-api source revision to installed module — blocked.
7. Compare firmware build/API and WMI management-TX constraints — in progress.
8. Review packet-capture v1 config and code path on exact source — pending exact source alignment.
9. Design isolated management-frame TX path with strict frame validation, TX completion, rate limiting, and safe failure handling — not started.
10. Compile offline against exact kernel/KMI and vendor dependencies — not started.
11. Static checks: module metadata, symbol CRCs, dependency closure, ABI and vermagic — not started.
12. Validate in a recoverable test environment; capture kernel logs and firmware health — not started.
13. Verify over-the-air TX using an independent receiver and benign test frames — not started.
14. Package patchset, test evidence, and rollback — initial patchkit exists; update after implementation.
15. Obtain explicit approval before replacing modules or flashing any partition — pending.

## Safety / rollback
- Do not bypass firmware capability checks, self-peer checks, or monitor-mode TX guard without source and firmware evidence.
- Do not modify WLAN firmware blobs as a first-line experiment.
- Do not unload or replace the live WLAN module for exploratory tests.
- No reboot or splash/boot-animation changes are authorized by this task.
- Injection remains unverified. A successful AF_PACKET send() is not proof of RF transmission.
