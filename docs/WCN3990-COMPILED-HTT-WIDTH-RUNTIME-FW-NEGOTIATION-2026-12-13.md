# Fogona compiled HTT address-width and runtime firmware negotiation

Date: 2026-12-13
Device build: `motorola/fogona_g/fogona:14/U1TFS34.100-35-14-1-14/fdc32-406269:user/release-keys`

## Executive findings

1. **The installed WLAN module uses the 64-bit HTT TX descriptor layout.** This is supported by the compiled descriptor initializer's actual field offsets, not merely by the AArch64 CPU architecture or a nearby defconfig.
2. **The running firmware's WMI-reported identity is available from sysfs:** `FW:3.2.4.0.32767.0 HW:WCN3990`, board version `0x23`, board-data revision `0x4`.
3. **The actual negotiated HTT protocol major/minor was not recoverable from the currently retained logs or exposed read-only sysfs.** Source confirms the host sends an HTT VERSION_REQ and consumes VERSION_CONF, but the response values are not logged in the current kernel/logcat buffers.
4. The original U1TFS firmware-API commit remains unknown. The descriptor width conclusion is based on the compiled binary's layout and is therefore stronger than a branch guess, but it does not recover the missing exact source dependency.

## 1. Compiled descriptor address-width evidence

Inspected file:
`/vendor_dlkm/lib/modules/qca_cld3_wlan.ko`

SHA-256:
`5b32ce0cad16707eab744993f0b61971272bed5d6697930fe88c875b9bd42320`

The retained ELF symbol table contains:
- `htt_tx_desc_init` at `0x418cb0`, size `0x764`
- `htt_tx_desc_frags_table_set` at `0x4183bc`, size `0x18`

AArch64 disassembly of `htt_tx_desc_init` shows:
- DWORD 0 is written at descriptor offset `+0x0`.
- DWORD 1 (frame length / MSDU ID) is written at `+0x4`.
- The peer-ID/channel-frequency word is written at descriptor offset `+0x10` (`str w8, [x23, #0x10]` at `0x418fa4` and `0x418fb4`).

In the HTT TX MSDU descriptor contract, the fragment-descriptor bus-address slot starts at byte offset 8. The peer-ID/channel-frequency word follows that address slot:
- 32-bit address layout: peer/channel word at byte offset 12.
- 64-bit address layout: peer/channel word at byte offset 16.

The compiled initializer writes peer/channel metadata at offset 16. This establishes the **64-bit HTT descriptor layout** in the inspected module. The same binary's `htt_tx_desc_frags_table_set` writes the low fragment-address word at offset 8; the address slot occupies bytes 8-15 in the 64-bit layout.

This is a descriptor ABI width finding. It does not prove that the DMA allocator ever returns addresses above 4 GiB, nor does it independently prove the loaded module image is byte-identical to the on-disk file.

Reference contract: Motorola/Qualcomm HTT headers select `HTT_TX_DESC_PEER_ID_OFFSET_BYTES_64 = 16` when `HTT_PADDR64` is enabled, versus offset 12 for the 32-bit layout. Public reference: https://android.googlesource.com/kernel/msm.git/+/dc5ba3aec0c47c04bf0e53508421eedb745fda8f/drivers/staging/fw-api/fw/htt.h

### Why the kernel config does not settle this

`/proc/config.gz` is available and confirms an ARM64 kernel with 48-bit physical address support. It does not contain `CONFIG_HTT_PADDR64`, because that is a QCACLD external WLAN-module build option rather than a normal in-tree kernel option. ARM64 or 48-bit CPU physical addressing alone would not prove the HTT descriptor ABI.

The recovered QCACLD source has `CONFIG_HTT_PADDR64=y` in `configs/monaco_gki_wlan_defconfig` and `configs/blair_gki_wlan_defconfig`. Those are candidate platform configs, not a recovered U1TFS generated WLAN config. They are supporting context only; the binary's peer/channel offset is the decisive evidence.

## 2. Runtime firmware identity: WMI service-ready data

Read-only sysfs:
`/sys/kernel/wifi/wlan/fw/1/version`

Observed value:
`FW:3.2.4.0.32767.0 HW:WCN3990 Board version: 23 Ref design id: 0 Customer id: 0 Project id: 0 Board Data Rev: 4`

The source implementation in `core/hdd/src/wlan_hdd_sysfs.c` formats this file from:
- `hdd_ctx->fw_version_info`
- `hdd_ctx->target_hw_name`
- `hdd_ctx->hw_bd_info`

The version fields are derived from `hdd_ctx->target_fw_version` and `target_fw_vers_ext`, which are populated from the WMA target configuration. The WMA target configuration is populated while processing firmware service-ready information. Thus this sysfs record is the running driver's WMI-reported target firmware/board identity, not just a string read from the firmware file.

The on-disk firmware payload independently contains:
`WLAN.HL.3.2.4-01161-QCAHLSWMTPLZ-1.82754.5`

The shared 3.2.4 generation is consistent. The sysfs version is the runtime-reported identity; the ELF string is the image's embedded build identifier.

## 3. HTT protocol version negotiation

Recovered QCACLD source flow:

1. `core/dp/htt/htt_h2t.c` builds a message whose type is `HTT_H2T_MSG_TYPE_VERSION_REQ` and sends it through HTC.
2. `core/dp/htt/htt_t2h.c` handles `HTT_T2H_MSG_TYPE_VERSION_CONF`.
3. The response's major and minor fields are copied into `pdev->tgt_ver.major` and `pdev->tgt_ver.minor`.
4. The host logs `target uses HTT version %d.%d; host uses %d.%d`.
5. A major-version mismatch triggers an incompatibility warning and assertion. A minor-version mismatch is explicitly treated as compatible with a warning.

This exchange is separate from the WMI service-ready firmware version reported in sysfs. The WMI firmware version `3.2.4.0.32767.0` must not be mistaken for an HTT protocol version.

## 4. Why the actual HTT negotiated numbers remain unknown

The current retained `dmesg` and `logcat` buffers contain no `target uses HTT version` or host/target negotiation line. The WLAN sysfs interface exposes the WMI firmware/board version but no HTT major/minor field. The available WLAN DP trace sysfs control is not a readable HTT version report in this environment.

Therefore:
- Runtime WMI firmware identity: **captured**.
- Runtime board identity/revision: **captured**.
- HTT VERSION_REQ / VERSION_CONF protocol flow: **confirmed from source**.
- Actual negotiated HTT target major/minor values: **not captured**.
- Exact host-side `HTT_CURRENT_VERSION_MAJOR/MINOR` for the missing U1TFS firmware-API pin: **not independently established**.

A reliable next capture would require retaining the boot-time QDF HTT trace for the VERSION_CONF event or adding a temporary, read-only diagnostic to a test build that reports `pdev->tgt_ver` after the existing handler processes the response. Do not change the production driver or send experimental HTT commands to obtain this value.

## 5. Loaded-module identity caveat

The on-disk module's vermagic remains `5.15.185-12424-gae34a7a07628`; the running kernel is `5.15.167-android13-8-00004-gc45ba1d7a722-ab13116688`. The live module SCM version matches the on-disk module SCM version, but that does not prove byte identity. The 64-bit descriptor finding is conclusive for the inspected on-disk module; matching the loaded image remains a separate verification item.

## Status

- Compiled HTT descriptor width: **64-bit layout confirmed**.
- Runtime WMI firmware version: **captured**.
- Runtime WCN3990 board ID/revision: **captured**.
- HTT version exchange mechanism: **confirmed**.
- Actual negotiated HTT major/minor: **not exposed in current retained logs/sysfs**.
- Exact U1TFS firmware-API dependency commit: **still missing**.
- No driver/firmware modifications, module reload, build, flash, reboot, or RF TX test performed.
