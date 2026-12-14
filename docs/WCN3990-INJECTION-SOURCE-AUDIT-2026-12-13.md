# WCN3990 injection source audit — 2026-12-13

## Scope and source pins

This is a source-level audit only. It does not transmit frames, load a module, change firmware, or alter device partitions.

- QCACLD: `MotorolaMobilityLLC/vendor-qcom-opensource-wlan-qcacld-3.0`, branch `android-14-release-u1tf34.100-35-5-3-1`, commit `ec0b37417c4c10ca6ce4ab7da5b499623b821275`.
- Host-common: `MotorolaMobilityLLC/vendor-qcom-opensource-wlan-qca-wifi-host-cmn`; Change-Id `Ic393d699a208bb54ff645bd8d2424b84becf5543` occurs on at least two public commit variants (`3e62b8084b54069be7d208fa7638d1114cebce55` and `63afef9dbc71b180eddc3fc1349f639fdb8aceee`). Neither is proven to be the U1TFS manifest pin.
- Firmware API checkout remains unresolved; exact U1TFS dependency lock not recovered.

## Confirmed raw TX machinery in the legacy OL datapath

In QCACLD `core/dp/txrx/ol_tx.h`, `ol_txrx_tx_is_raw()` recognizes `OL_TX_SPEC_RAW`, `OL_TX_SPEC_NO_AGGR`, and `OL_TX_SPEC_NO_ENCRYPT`. `ol_txrx_tx_raw_subtype()` sets the 802.11-header-present bit and optional no-aggregation/no-encryption bits.

In `core/dp/txrx/ol_tx_ll.c`, `ol_tx_non_std_ll()` prepares a TX descriptor, applies `htt_pkt_type_raw` and the subtype through `htt_tx_desc_type()`, and submits through `ol_tx_send()`. The helper is built only in the non-Lithium/non-Beryllium Kbuild branch, with `ol_tx_ll.o` additionally gated by `CONFIG_LL_DP_SUPPORT`. The legacy `ol_ops_misc` table registers `.tx_non_std = ol_tx_non_std`.

This proves a legacy non-standard raw-data TX mechanism exists in this QCACLD source. It does **not** prove that the installed WCN3990 module was built with this branch/configuration, that a monitor vdev is a valid TX vdev, that firmware accepts these raw frames, or that OTA transmission succeeds.

## Important distinction: host-common DP 3.0 path

The host-common commit has a separate `dp_tx_non_std()` implementation in `dp/wifi3.0/dp_tx.c`. It sets a TDLS marker only for `OL_TX_SPEC_NO_FREE`, then calls `dp_tx_send(soc_hdl, vdev_id, msdu_list)`. It does not forward `tx_spec` into the DP send path and does not select the raw HTT descriptor type.

That function is registered in `dp/wifi3.0/dp_main.c` as `.tx_non_std = dp_tx_non_std` when `FEATURE_WLAN_TDLS` is enabled and `DP_PEER_EXTENDED_API` is enabled. Therefore, do not assume that the legacy `ol_tx_non_std_ll()` raw-descriptor behavior is present in a build using the host-common DP 3.0 implementation. The selected Kbuild branch and actual module configuration must be established first.

## Monitor-vdev evidence

Host-common `dp_mon.c` registers `txrx_get_mon_vdev_from_pdev` and returns the monitor vdev ID when `pdev->monitor_pdev->mvdev` exists. This is a lookup helper, not a TX operation. No inspected code wires that monitor-vdev lookup into a raw TX entry point.

## Injection implementation status

- Raw HTT descriptor machinery: **present in legacy OL source**.
- Raw TX behavior in DP 3.0 `dp_tx_non_std`: **not implemented by this function**; `tx_spec` is discarded apart from the TDLS `NO_FREE` marker.
- Monitor vdev lookup: **present in DP 3.0**, but no verified monitor-vdev TX adapter.
- Exact installed datapath generation/configuration: **not yet established**.
- Exact FW-API revision and matching firmware schema: **unresolved**.
- Firmware acceptance / WCN3990 raw-data support: **unverified**.
- Independent OTA receiver test: **not performed**.
- Patch, build, install: **not performed**.

## Why no speculative patch was added

The source has two materially different datapath implementations. Adding a call into the legacy OL path without proving it is selected could create dead or ABI-incompatible code. Routing raw frames through DP 3.0 while discarding descriptor flags would silently send them through the ordinary data path. Selecting a monitor vdev without proving its TX context, peer/search metadata, buffer ownership, completion path, and firmware descriptor contract could corrupt memory or wedge the WLAN datapath.

The safe next engineering step is to identify the exact datapath configuration from the installed module/build artifacts and recover the matching firmware API. Then validate the selected TX path in a controlled lab with a harmless locally generated test frame and an independent receiver. A successful `sendto()` or host enqueue is not proof of RF transmission.

## Source locations

- QCACLD raw flag helpers: `core/dp/txrx/ol_tx.h` (`ol_txrx_tx_is_raw`, `ol_txrx_tx_raw_subtype`).
- QCACLD legacy raw descriptor: `core/dp/txrx/ol_tx_ll.c` (`ol_tx_non_std_ll`).
- QCACLD legacy ops registration: `core/dp/txrx/ol_txrx.c` (`ol_ops_misc`).
- Kbuild generation split: `Kbuild`, sections `TXRX` and `DP 3.0`.
- Host-common DP 3.0 non-standard TX: `dp/wifi3.0/dp_tx.c` (`dp_tx_non_std`).
- Host-common DP 3.0 ops registration: `dp/wifi3.0/dp_main.c` (`dp_ops_misc`).
- Monitor vdev lookup: `dp/wifi3.0/monitor/dp_mon.c` (`dp_get_mon_vdev_from_pdev_wifi3`).
