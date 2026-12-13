# Monitor-vdev and legacy OL TX context findings

Date: 2026-12-13

Related report: `WCN3990-INSTALLED-OL-TX-BINARY-CROSS-REFERENCE-2026-12-13.md`.

## Monitor-vdev discovery is not a transmit implementation

The legacy OL operation table registers `txrx_get_mon_vdev_from_pdev`. The implementation in `core/dp/txrx/ol_txrx.c` simply returns `pdev->monitor_vdev->vdev_id`. It does not return a vdev handle, build a TX descriptor, choose a peer, or submit a frame. The only QCACLD call site found in the monitor RX helper uses this getter to enable monitor mode with `cdp_set_monitor_mode()`.

The monitor vdev pointer is assigned during OL vdev attachment when `cds_get_conparam() == QDF_GLOBAL_MONITOR_MODE`. That proves the legacy datapath tracks a monitor vdev in global monitor operation. It does not prove that arbitrary raw TX is supported from that vdev.

## Generic non-standard TX descriptor context

The legacy `ol_tx_non_std_ll()` path:
- resolves the supplied vdev ID through the ordinary OL vdev lookup;
- initializes the MSDU info with the pdev's configured `htt_pkt_type`;
- sets `msdu_info.peer = NULL`;
- allocates and initializes the descriptor through `ol_tx_prepare_ll()` / `ol_tx_desc_ll()`;
- overrides the HTT descriptor to `htt_pkt_type_raw` only when a raw TX-spec branch is selected;
- submits through `ol_tx_send()`, which ultimately calls `htt_tx_send_std()` and tracks the descriptor's download/firmware references.

The descriptor initializer writes the vdev ID, checksum and encryption metadata, allocates a TX descriptor, initializes the HTT descriptor, and maps packet fragments. In the source examined, it does not itself reject a NULL peer pointer. That is not enough to conclude firmware accepts peerless raw frames: firmware-side validation, target-specific HTT descriptor layout, and WCN3990 behavior remain unknown until the exact firmware API and target contract are recovered.

## Current conclusion

There is a plausible generic raw-data descriptor route in the legacy OL datapath, and a monitor-vdev ID can be discovered in global monitor mode. However, the source contains no monitor-specific TX operation or established monitor-vdev raw-TX caller. The current evidence is insufficient to safely patch or enable injection.

The next meaningful prerequisite is exact target firmware API/descriptor metadata for this U1TFS build, followed by ABI verification and a controlled build. Do not infer support from the monitor-vdev getter or from the existence of `htt_pkt_type_raw` alone.

No driver/firmware modification, build, install, reload, reboot, partition write, or RF TX test was performed.
