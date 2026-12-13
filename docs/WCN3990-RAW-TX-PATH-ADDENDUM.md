# WCN3990 raw TX path — source trace addendum

Date: 2026-12-13
Target: Motorola Fogona / XT2413V, installed build U1TFS34.100-35-14-1-14

## Newly confirmed in the recovered QCACLD source tree

The recovered `motorola-qcacld-u1tf/tree` contains a generic non-standard datapath TX entrypoint and raw descriptor preparation:

- `core/dp/txrx/ol_tx.h`: `ol_tx_non_std()` resolves a vdev and dispatches to `ol_tx_non_std_ll()` (or the high-latency implementation when configured).
- `core/dp/txrx/ol_tx_ll.c`: `ol_tx_non_std_ll()` prepares an MSDU descriptor, chooses `htt_pkt_type_raw` when the TX specification is classified as raw, then submits through `ol_tx_send()`.
- `core/dp/txrx/ol_tx_classify.c`: raw frame format selects `htt_pkt_type_raw`; the code expects a valid 802.11 header and derives TID from frame type/subtype.
- `core/dp/txrx/ol_txrx.c`: registers `.tx_non_std = ol_tx_non_std` in the datapath misc-ops table.
- `core/wma/src/wma_data.c`: an existing TDLS control path calls `cdp_tx_non_std(..., OL_TX_SPEC_NO_FREE, skb)` after converting an 802.11 frame to 802.3 and setting callback/lifetime state. This is not a monitor injection implementation.
- `components/p2p/core/src/wlan_p2p_off_chan_tx.c`: P2P action-frame management TX uses a separate management TX API with a valid P2P vdev and peer, plus download/OTA completion callbacks.

## What this establishes

The source has generic raw-packet descriptor handling and an internal non-standard TX API. It also has a separate management-frame TX route. These are useful building blocks, but their existence alone does not establish that the WCN3990 firmware accepts arbitrary raw frames from a monitor interface.

## Why no monitor TX patch is applied yet

The recovered QCACLD tree has unresolved sibling links:

- `tree/cmn -> ../qca-wifi-host-cmn`
- `tree/api -> ../fw-api`

Those directories are absent. The exact host-common revision is still represented only by the installed module fingerprint `cmn:Ic393d699a2`; the matching FW-API revision and original U1TFS34.100-35-14-1-14 manifest/CI lock are also missing.

Without the exact CDP/OL public ops ABI, it is not safe to add or call a new `cdp_tx_non_std` interface from a monitor netdev. The raw descriptor path also relies on a valid datapath vdev, descriptor ownership rules, TID/peer context, completion semantics, and target transport capabilities. The recovered source does not prove that a monitor vdev has those properties on this device.

The existing P2P management TX function is not a general raw data-frame injection API: it requires a P2P transaction context, resolves a peer from frame addresses, and registers management download/OTA completion callbacks.

## Required implementation sequence

1. Recover the exact `qca-wifi-host-cmn` and `fw-api` checkouts from the original build manifest or CI workspace.
2. Verify the `cdp_tx_non_std` signature, `struct ol_txrx_ops` layout, callback ownership, and compile-time guards against those exact headers.
3. Verify the installed firmware's advertised raw/native-WiFi TX transport capability and any WMI frame-injection service/command schema from the matching FW-API.
4. Establish a supported non-monitor TX vdev context and peer/ring/descriptor lifecycle. Do not assume a monitor vdev is TX-capable.
5. Add a dedicated, opt-in adapter only after the above checks; reject unsupported frame formats and unavailable capabilities rather than falling back to guessed descriptor settings.
6. Build against the exact kernel ABI and dependencies, then validate in an authorized lab with an independent receiver. A successful enqueue or `sendto()` is not OTA proof.

## Current disposition

- Monitor RX: previously demonstrated on the device.
- Existing management TX: source path identified; target-specific capability not independently verified.
- Generic raw descriptor preparation: present in recovered source.
- Monitor-interface raw TX adapter: not implemented.
- WCN3990 firmware raw TX acceptance: unverified.
- Independent over-the-air TX: not tested.

No device module, firmware, partition, or radio configuration was changed by this source inspection.
