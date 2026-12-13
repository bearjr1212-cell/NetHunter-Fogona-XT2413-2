# WCN3990 injection-path investigation — r4
Date: 2026-12-13
Target: Motorola moto g play 2024 / fogona / XT2413-2 / Android 14

## Exact installed WLAN module identity
- Module: `/vendor_dlkm/lib/modules/qca_cld3_wlan.ko`
- SHA-256: `5b32ce0cad16707eab744993f0b61971272bed5d6697930fe88c875b9bd42320`
- SCM: `g1cf1a5c7cecc`
- Embedded build tag: `2.0.9.21O +PANIC_ON_BUG; cld:I7979fa84af; cmn:Ic393d699a2; dev:wlan`
- Exact source checkouts corresponding to CLD Change-Id `I7979fa84af` and CMN Change-Id `Ic393d699a2` have not been recovered. The locally available QCACLD U1TF reference archive has broken/unavailable `cmn` and `api` symlink targets and is not exact target source.

## Management TX route established from available reference source
1. cfg80211 `.mgmt_tx` -> `wlan_hdd_mgmt_tx()` -> `__wlan_hdd_mgmt_tx()`.
2. HDD parses frame-control type/subtype. Authentication management frames in STA/SAP/P2P modes take `sme_send_mgmt_tx()`; other management frames take `wlan_cfg80211_mgmt_tx()`.
3. `wlan_cfg80211_mgmt_tx()` packages vdev id, channel, wait, flags, frame buffer and length, then calls `ucfg_p2p_mgmt_tx()`.
4. The shared P2P/mgmt_txrx implementation is missing from the local source checkout, so the precise policy/type filter and callback sequence to WMA cannot be verified from that tree.
5. The available WMA reference implementation `wma_mgmt_unified_cmd_send()` checks `wmi_service_mgmt_tx_wmi`. If present it calls `wmi_mgmt_unified_cmd_send()`. Otherwise it stores the descriptor id and falls back to `cdp_mgmt_send_ext()` (HTT management TX).
6. The WMA completion path retrieves the descriptor buffer and vdev id, then dispatches completion status to the mgmt_txrx completion handler.

## What the installed module itself confirms
Embedded strings in the exact installed module include:
- `FW doesnot support WMI_SERVICE_MGMT_TX_WMI, Use HTT interface for Management Tx`
- `WMI_PDEV_FRAME_INJECT_CMDID send returned Error %d`
- `WMI_MGMT_TX_CMDID`, `WMI_MGMT_TX_SEND_CMDID`, and management completion statuses.
- `wlan_mgmt_txrx_mgmt_frame_tx`, `p2p_mgmt_tx`, `p2p_process_mgmt_tx`, and management completion symbols.

Interpretation: the module contains both a management-TX fallback path and a PDEV frame-injection command error path. These strings do not prove the running firmware advertises the management-TX service or accepts PDEV frame injection. Exact WMI command TLV/schema and firmware acceptance remain unverified.

## Raw HTT TX path in the available U1TF reference source
- `ol_tx_non_std_ll()` can select `htt_pkt_type_raw` for raw TX specifications and sets raw subtype flags for 802.11 header-present, no-aggregation and no-encryption cases.
- It prepares the low-latency TX descriptor (`ol_tx_prepare_ll()` / `ol_tx_desc_ll()`), then sends through `ol_tx_send()`.
- `htt_tx_desc_init()` writes `HTT_H2T_MSG_TYPE_TX_FRM`, packet type/subtype, vdev id, extended TID, length, MSDU id and peer/channel fields; the descriptor is DMA-mapped and prepended to the netbuf before HIF/HTT submission.
- `htt_pkt_type_raw` is distinct from `htt_pkt_type_mgmt` and `htt_pkt_type_native_wifi`. The management API `ol_txrx_mgmt_send_ext()` builds a management descriptor and selects `htt_pkt_type_mgmt` (or native-WiFi framing for integrated SoC). Do not confuse this with raw data injection.
- This source is a reference only until CLD/CMN/FW-API revisions are matched to the module build tag.

## Vdev context snapshot
- Current module `con_mode=0` (normal mode).
- `wlan0` is UP; `p2p0` is DOWN.
- `wlan0` is therefore an existing non-monitor vdev candidate, but no raw TX attempt was made and its suitability for a monitor-originated frame is not established.
- The reference source explicitly warns that TX in global monitor mode can cause a target assert. Do not attach ordinary `hdd_hard_start_xmit` to the monitor netdev or attempt TX through a monitor vdev.

## Management-frame type acceptance
Not established. The generic HDD path has a special authentication-frame branch and otherwise delegates to P2P mgmt_tx. The exact P2P/mgmt_txrx subtype validation is in the missing CMN checkout. The installed module's strings do not enumerate firmware-accepted frame subtypes. No active frame-type matrix test has been run.

## RF verification
Not performed. Earlier `sendto()` success and driver submission counters are not RF evidence. Current `wlan0` is up but `iw` is unavailable in the root shell; no independent monitor receiver/capture device is connected to this workflow. A valid proof requires an independent receiver capturing the exact test frame (matching transmitter MAC, sequence number, subtype and payload marker) while the transmitter records driver/firmware completion.

## Decision
No monitor TX patch implemented. The required gate is not met because exact CLD/CMN/FW-API source mapping, firmware command/service acceptance, and independent RF receiver verification are still missing. Preserve the RX-only monitor netdev. Do not change module, firmware, boot partitions, or reboot.

## Next blockers
1. Recover source revisions matching `cld:I7979fa84af` and `cmn:Ic393d699a2`, plus the matching FW-API revision.
2. Trace `wlan_mgmt_txrx_mgmt_frame_tx()` and its LMAC target ops in that exact source; establish the `WMI_PDEV_FRAME_INJECT_CMDID` argument layout and any WCN3990-specific guards.
3. Read firmware service-ready capabilities / runtime logs and test only harmless management frames on a supported non-monitor vdev.
4. Only if raw injection is supported, implement a dedicated monitor TX adapter that uses the valid non-monitor vdev and exact HTT/raw descriptor API, with proper completion, queue and ownership handling.
5. Verify each benign test frame on a separate receiver before claiming RF injection works.

## Source-recovery addendum (GitHub branch/commit verification)

### QCACLD exact change identified
The installed module tag `cld:I7979fa84af` is confirmed as the Gerrit Change-Id on the head commit of Motorola branch `android-14-release-u1tf34.100-35-5-3-1`.
- Repository: `MotorolaMobilityLLC/vendor-qcom-opensource-wlan-qcacld-3.0`
- Branch head: `ec0b37417c4c10ca6ce4ab7da5b499623b821275`
- Commit Change-Id: `I7979fa84af0295d21d4afe1b876af494a5b8fed8`
- Commit subject: `qcacld-3.0: Correcting the TSInfo structure size according to the Spec`
- This validates the CLD branch association, but does not itself identify the matching CMN or FW-API revisions.

### Shared host-common still unmatched
The published Motorola host-common repository has no `u1tf`/`u1tfs` branch among its returned Android 14 branches. The closest inspected branch `android-14-release-u1tcs34.22-64-19-4-1` has head commit `230be1f3a6668b08c3db144524b0513e3844911d` and `VERSION.txt` reports `wlan-cmn.driver.lnx.1.0 version 5.1.1.17I`, matching CLD component version `5.1.0.22C`; it does not identify the module's `cmn:Ic393d699a2` Change-Id. Do not assume it is exact.

### Firmware API still unmatched
The Motorola FW-API repository likewise has no returned `u1tf`/`u1tfs` branch. Its inspected `android-14-release-u1rd34.80-40` branch has head `46e2fa2d6d946266ae4a9eacc76f5b56ccba3363`, not a U1TF source mapping. Its `fw/wmi_services.h` includes the generic management TX service IDs (`WMI_SERVICE_MGMT_TX_HTT=75`, `WMI_SERVICE_MGMT_TX_WMI=76`), but this is not proof of target firmware support. Its `fw/wmi.h` does not contain `WMI_PDEV_FRAME_INJECT_CMDID` in the inspected branch. Therefore this branch cannot be used to infer the installed module's injection-command schema.

### Conclusion
CLD source branch mapping is now confirmed. The exact CMN Change-Id `Ic393d699a2` and the FW-API revision used by the installed module remain unresolved. No firmware API substitution or monitor-TX patch is safe yet. Continue by recovering the exact CMN commit from the Motorola build manifest/CI metadata or matching Gerrit review, then obtain the FW-API revision pinned by that same build manifest.
