# Installed WCN3990 legacy OL TX binary cross-reference

Date: 2026-12-13

## Scope and confidence

This report examines the on-device file `/vendor_dlkm/lib/modules/qca_cld3_wlan.ko` and compares its AArch64 disassembly with the recovered QCACLD source checkout at `/data/local/tmp/wlan-src/qcacld` (device-family branch `android-14-release-u1tf34.100-35-5-3-1`, commit `ec0b37417c4c10ca6ce4ab7da5b499623b821275`). The host-common checkout at `/data/local/tmp/wlan-src/host-cmn`, commit `63afef9dbc71b180eddc3fc1349f639fdb8aceee`, is one public commit carrying the module's `cmn:` Change-ID; a second public commit carries the same Change-ID, so this checkout is not proven to be the exact U1TFS dependency.

This is a binary/source cross-reference, not a proof that the loaded module is byte-identical to the on-disk file, nor a proof of successful over-the-air transmission. The module's on-disk vermagic is `5.15.185-12424-gae34a7a07628`; the running kernel is `5.15.167-android13-8-00004-gc45ba1d7a722-ab13116688`. The live module's `/sys/module/wlan/scmversion` matches the on-disk module's `g1cf1a5c7cecc`, but this alone does not establish byte identity.

On-disk SHA-256:
`5b32ce0cad16707eab744993f0b61971272bed5d6697930fe88c875b9bd42320`

## Binary observations

The ELF symbol table in the on-disk module contains:

- `ol_tx_non_std_ll` — global function, 0x27c bytes, address `0x40d74c`
- `ol_tx_non_std` — local function, 0xd0 bytes, address `0x3feb68`
- `ol_tx_send_nonstd` — global function, 0x8c bytes, address `0x40bf48`
- `ol_tx_send` — global function, 0xc4 bytes, address `0x40bde0`
- `ol_tx_desc_ll` — global function, 0x2bc bytes, address `0x407874`
- `cdp_tx_non_std` — local function, 0xc0 bytes, address `0x4d46ac`

The AArch64 disassembly of `ol_tx_non_std_ll` contains a descriptor-preparation call followed by branches testing the TX-spec argument. In the branch corresponding to the raw TX flags, the code loads the HTT TX descriptor, masks and rewrites descriptor control bits, and stores the result before continuing into the send path. The function subsequently calls the normal `ol_tx_send` path.

The wrapper `ol_tx_non_std` resolves a vdev by ID and dispatches through the OL operation table to the low-level implementation. The CDP wrapper `cdp_tx_non_std` validates the operation pointer and dispatches through the registered non-standard TX callback.

These findings establish that raw-data descriptor handling is compiled into the inspected on-disk module. They do not establish that a monitor vdev has a valid peer/context or that the firmware accepts every raw subtype.

## Source cross-reference

In the recovered QCACLD source:

- `core/dp/txrx/ol_tx_ll.c:123` defines `ol_tx_non_std_ll()`.
- It initializes `msdu_info.htt.info.l2_hdr_type` from the pdev's configured packet type and sets `tx_comp_req = 0`.
- It calls `ol_tx_prepare_ll()` for each MSDU.
- It sets `msdu_info.peer = NULL`.
- If `tx_spec` is non-standard, it checks `OL_TX_SPEC_NO_FREE` first, then TSO, then native-Wi-Fi no-encrypt, and only then `ol_txrx_tx_is_raw()`.
- The raw branch obtains subtype bits from `ol_txrx_tx_raw_subtype()`, calls `htt_tx_desc_type(..., htt_pkt_type_raw, sub_type)`, and then calls `ol_tx_send()`.

In `core/dp/txrx/ol_tx.h`, `ol_txrx_tx_is_raw()` recognizes `OL_TX_SPEC_RAW`, `OL_TX_SPEC_NO_AGGR`, and `OL_TX_SPEC_NO_ENCRYPT`. `ol_txrx_tx_raw_subtype()` sets the 802.11-header-present bit and optional no-aggregation/no-encryption subtype bits.

The Kbuild fragment at `Kbuild:2011` includes `ol_tx_ll.o` only in the non-Lithium/non-Beryllium legacy branch and when `CONFIG_LL_DP_SUPPORT=y`. The linked `ol_tx_non_std_ll` symbol and its disassembled body prove the low-level function is present in the inspected module. They do not independently recover every original build configuration value.

The OL operation table in `core/dp/txrx/ol_txrx.c` registers `.tx_non_std = ol_tx_non_std`.

## Critical limitation: existing caller is TDLS, not monitor injection

The inspected QCACLD call-site search found the non-standard TX call in `core/wma/src/wma_data.c` in the TDLS data path. That caller:

1. Requires an OTA acknowledgement completion callback.
2. Removes the 802.11 header and decapsulates the payload to 802.3.
3. Clears the skb control buffer and terminates the list.
4. Stores completion bookkeeping.
5. Calls `cdp_tx_non_std(..., OL_TX_SPEC_NO_FREE, skb)`.
6. Performs explicit callback and ownership cleanup on rejection.

This caller does not request `OL_TX_SPEC_RAW`, `OL_TX_SPEC_NO_AGGR`, or `OL_TX_SPEC_NO_ENCRYPT`. In addition, because `ol_tx_non_std_ll()` tests `OL_TX_SPEC_NO_FREE` before the raw branch, simply combining `NO_FREE` with raw flags would take the NO_FREE branch and skip raw descriptor selection.

Therefore the presence of raw descriptor support in the binary is not a ready-made injection API. A separate, correctly owned caller must provide an appropriate 802.11 frame buffer, choose compatible TX flags, use a valid vdev/TX context, handle rejected buffers and completion semantics, and satisfy the target firmware's descriptor/peer requirements. The TDLS caller cannot safely be copied as-is.

## Monitor-vdev implication

The OL common operation table registers `txrx_get_mon_vdev_from_pdev`, but this is a monitor-vdev lookup operation, not a monitor-specific transmit callback. No evidence in this inspection establishes that the monitor vdev can be passed to `ol_tx_non_std()` with a valid TX descriptor context, peer state, and completion lifecycle.

## Remaining blockers

1. Recover the exact U1TFS firmware API/descriptor definitions and verify the raw subtype values and target expectations.
2. Trace monitor-vdev creation and teardown, vdev ID mapping, peer/context requirements, and whether the selected monitor vdev is eligible for legacy OL TX.
3. Verify buffer ownership and completion handling for a dedicated caller that does not misuse `OL_TX_SPEC_NO_FREE`.
4. Match the loaded module image to the on-disk module despite the vermagic discrepancy.
5. Build against the exact kernel and WLAN dependency revisions.
6. Validate RF transmission with an independent receiver. A successful host-side enqueue or syscall return is not proof of OTA transmission.

## Safety/status

No driver or firmware was modified. No module was installed or reloaded. No kernel build, flash, partition write, or reboot was performed. No packet-injection RF test was performed.
