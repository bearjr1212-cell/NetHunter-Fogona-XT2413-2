# WCN3990 firmware API and HTT TX descriptor recovery

Date: 2026-12-13
Target build: `U1TFS34.100-35-14-1-14`
Device: Moto G Play 2024 / Fogona / SM6225 / WCN3990

## Executive result

The exact firmware-API revision selected by the original U1TFS build is still **not recovered**. The public Motorola `vendor-qcom-opensource-wlan-fw-api` repository has Android 14 branches for U1RD, U1TR, U1SQ, U1UG and other product lines, but its branch inventory contains no U1TF or U1TFS branch. The original repo manifest and CI dependency lock are also still missing.

A useful result is now established: the published U1RD, U1TR and U1SQ Android 14 firmware-API headers expose the same relevant legacy HTT TX descriptor layout and raw subtype values. This is a strong cross-branch ABI baseline, but not proof that one of those branch commits was used to build the installed U1TFS firmware.

The actual device firmware payload was also inspected. `/vendor/firmware_mnt/image/wlanmdsp.mbn` is an ELF32 little-endian Hexagon executable and contains:
`QC_IMAGE_VERSION_STRING=WLAN.HL.3.2.4-01161-QCAHLSWMTPLZ-1.82754.5`.

Payload SHA-256:
`5f4144b03741c7b2d06af47e4de458feaea732c43220576c38c8b945efb537df`.

This identifies the on-disk firmware build string, but does not by itself identify the exact public firmware-API header commit or prove the currently running firmware image's in-memory identity.

## Public firmware-API branch audit

Repository:
`MotorolaMobilityLLC/vendor-qcom-opensource-wlan-fw-api`
https://github.com/MotorolaMobilityLLC/vendor-qcom-opensource-wlan-fw-api

No U1TF/U1TFS branch was returned by branch searches or the complete public branch inventory.

Nearby Android 14 candidates inspected:

| Branch | Branch-head commit | `fw/htt.h` blob |
|---|---|---|
| `android-14-release-u1rd34.80-40` | `46e2fa2d6d946266ae4a9eacc76f5b56ccba3363` | `3aeba5a6560258c88a740839681969bacb59eca6` |
| `android-14-release-u1tr34.8-19-11` | `65f022dc4d90ef4360886175fdf87a3b38ae9acb` | `e19ec757edafb5b12b5ee2eba70baf743de7cd07` |
| `android-14-release-u1sq34.52-21-1` | `6462d09260b09d9d145c29c8997be5d3a2c5645d` | `0b6c085ad6236f1a15a6cb4661a5afc7e2518558` |

The three `htt.h` files are not byte-identical, but the raw subtype definitions, descriptor word fields, descriptor structure field widths, and peer/channel offsets examined below agree. Their `fw/htt_common.h` file is shared at blob `0a6c4ed1a2c5575d9dd70f22c055f26da895be34`.

Do not substitute one of these candidate branch heads into the U1TFS build until the original dependency pin or equivalent binary/source validation is obtained.

## Recovered legacy HTT TX descriptor contract

The following definitions are common to the inspected Android 14 candidate headers.

### Packet type values

From `fw/htt_common.h`:

| Value | Packet type |
|---:|---|
| 0 | `htt_pkt_type_raw` |
| 1 | `htt_pkt_type_native_wifi` |
| 2 | `htt_pkt_type_ethernet` |
| 3 | `htt_pkt_type_mgmt` |
| 4 | `htt_pkt_type_eth2` |

The raw TX path uses packet type 0.

### Raw packet subtype

From `fw/htt.h`:

| Bit | Mask | Meaning |
|---:|---:|---|
| 0 | `0x01` | 802.11 MAC header is present |
| 1 | `0x02` | Do not aggregate |
| 2 | `0x04` | Do not encrypt |
| 3 | `0x08` | Do not run TX classification; put frame in the misc TX queue |
| 4 | `0x10` | Append Copy-Engine classification results |

The QCACLD helper `ol_txrx_tx_raw_subtype()` starts with bit 0 set and adds bits for the requested no-aggregation/no-encryption behavior. It does not set bit 3 by default.

Important semantic: the descriptor header says that for raw frames with bit 3 set, the vdev ID field is not relevant/valid. That is not a generic instruction to set bit 3; it is a special target behavior that must be used only when the caller and firmware contract require it.

### DWORD 0: flags and metadata

| Bits | Field | Mask / value |
|---|---|---|
| 0-7 | HTT message type | `msg_type:8` |
| 8-12 | Packet subtype | `0x00001f00`, shift 8 |
| 13-15 | Packet type | `0x0000e000`, shift 13 |
| 16-21 | VDEV ID | `0x003f0000`, shift 16 |
| 22-26 | Extended TID | `0x07c00000`, shift 22 |
| 27 | Postponed | `0x08000000` |
| 28 | Extension descriptor follows | `0x10000000` |
| 29-30 | Checksum offload | `0x60000000`, shift 29 |
| 31 | TX completion request | `0x80000000` |

### DWORD 1

- Bits 0-15: MSDU frame length in bytes (`0x0000ffff`).
- Bits 16-31: MSDU ID (`0xffff0000`).

### DWORD 2 onward: fragment pointer and peer/channel metadata

The descriptor template supports both bus-address widths:

- 32-bit address variant: fragment descriptor pointer at byte offset 8; peer ID at byte offset 12; channel frequency shares the next 16-bit halfword.
- 64-bit address variant: little-endian 64-bit fragment descriptor pointer at byte offset 8; peer ID at byte offset 16; channel frequency shares the next 16-bit halfword.

The header defines:
- `HTT_TX_DESC_PEER_ID_OFFSET_BYTES_32 = 12`
- `HTT_TX_DESC_PEER_ID_OFFSET_BYTES_64 = 16`
- Peer ID is the low 16 bits.
- Channel frequency is the high 16 bits of the same DWORD; zero means the vdev's home channel.

Therefore the HTT MSDU descriptor is 16 bytes for the 32-bit bus-address variant and 20 bytes for the 64-bit variant.

**The active U1TFS build's `HTT_PADDR64` compile setting has not yet been proven from its original build configuration.** The recovered QCACLD source's `blair_gki_wlan_defconfig` sets `CONFIG_HTT_PADDR64=y`, but that file is only a candidate config until the exact Fogona build configuration is recovered. The AArch64 kernel/module alone does not prove the HTT bus-address ABI selection.

## Cross-reference to installed QCACLD binary and source

Previously inspected on-disk module:
`/vendor_dlkm/lib/modules/qca_cld3_wlan.ko`
SHA-256:
`5b32ce0cad16707eab744993f0b61971272bed5d6697930fe88c875b9bd42320`.

The module contains the legacy OL symbols `ol_tx_non_std_ll`, `ol_tx_non_std`, `ol_tx_send_nonstd`, `ol_tx_send`, `ol_tx_desc_ll`, and `cdp_tx_non_std`. Its AArch64 `htt_tx_desc_init` disassembly is present at symbol address `0x418cb0`, size `0x764`. The function's first-DWORD assembly constructs the packet type/subtype/vdev/TID/control bits in the expected packed word and stores the result into the HTT descriptor. This is consistent with the legacy descriptor contract above.

The recovered QCACLD source checkout is:
- Branch: `android-14-release-u1tf34.100-35-5-3-1`
- Commit: `ec0b37417c4c10ca6ce4ab7da5b499623b821275`

Its `core/dp/ol/inc/ol_htt_tx_api.h` implements `htt_tx_desc_type()` by clearing the packet-type and packet-subtype masks in DWORD 0, then writing the selected values using the HTT field macros. The legacy `ol_tx_non_std_ll()` calls it with `htt_pkt_type_raw` and the subtype from `ol_txrx_tx_raw_subtype()`.

The installed module's on-disk vermagic still differs from the running kernel's release string. The live module SCM version matches the on-disk module SCM version, but byte identity of the loaded module is not proven.

## Device firmware and board-data evidence

On-device files inspected:

| File | Size | SHA-256 |
|---|---:|---|
| `/vendor/firmware_mnt/image/wlanmdsp.mbn` | 3,820,064 bytes | `5f4144b03741c7b2d06af47e4de458feaea732c43220576c38c8b945efb537df` |
| `/vendor/firmware_mnt/image/bdwlan_fogona_ipa.bin` | 26,328 bytes | `962b5a6829190ba8b64c84d41c29248571e8bf7ec778d5f162cc5cfaba86a686` |
| `/vendor/firmware_mnt/image/bdwlan_fogona_epa.bin` | 26,328 bytes | `411677bd19a34eb9baba36ee5a70ac4b2192cad422defeb912bfae5422c87b8d` |
| `/vendor/firmware_mnt/image/regdb.bin` | 19,348 bytes | `cb0eb41653dea5dd3766bc6766e666dfd3c15653ab596b8a5324056b36327b8e` |

Both Fogona board-data variants are present. This inspection did not establish which BDF was selected at runtime. The module's `fwpath` parameter is blank; no retained boot log line identified the negotiated firmware API/HTT version or active BDF.

The firmware build string is useful for identifying the payload generation, but it does not expose the source revision of the host's `fw-api` headers. The firmware's internal HTT/WMI version negotiation values still need a boot-time log or a supported runtime diagnostic.

## Public -1-21 archive comparison — 2026-12-14

The Lolinet RETUS mirror lists the XT2413-2 factory archive `XT2413-2_FOGONA_RETUS_14_U1TFS34.100-35-14-1-21_subsidy-DEFAULT_regulatory-DEFAULT_cid50_CFC.xml.zip` (4,752,464,682 bytes). VioletOS documents its archive SHA-256 as `4526020e38b50bf4d4916c290b28fd38518c57c25cfe6d52ee28c1cedfc5d99f` and provides an extractor for its WLAN firmware:

- Mirror directory: https://mirrors.lolinet.com/firmware/lenomola/2024/fogona/official/RETUS/
- Extraction source: https://github.com/Immortal-Protocols/VioletOS/blob/main/targets/moto-g-play-2024/extract_wlan.py
- Archive details: https://github.com/Immortal-Protocols/VioletOS/blob/main/targets/moto-g-play-2024/README.md

Rather than downloading the full archive, the `radio.img` ZIP member was fetched with HTTP range requests. Its extracted 98,363,136-byte image matched the extractor's pinned SHA-256 `0030f0def1307c2b9c831f6ad907b2ed79269341aca48dba2d9cd9fb35218e5f`. Read-only extraction of its modem filesystem found:

| File | Candidate -1-21 size | Candidate SHA-256 | Comparison with recorded device -1-14 |
|---|---:|---|---|
| `wlanmdsp.mbn` | 3,820,116 bytes | `8b0c00b5c14725c8a51f737dc0bdbdae221b4ab040baf12f2d9f0ba275a7910e` | Different from 3,820,064-byte device file (`5f4144b03741c7b2d06af47e4de458feaea732c43220576c38c8b945efb537df`); candidate build string is `WLAN.HL.3.2.4-01161-QCAHLSWMTPLZ-1.82754.6`, versus device `.5`. |
| `bdwlan_fogona_ipa.bin` | 26,328 bytes | `962b5a6829190ba8b64c84d41c29248571e8bf7ec778d5f162cc5cfaba86a686` | Hash matches the recorded device file. |
| `bdwlan_fogona_epa.bin` | 26,328 bytes | `411677bd19a34eb9baba36ee5a70ac4b2192cad422defeb912bfae5422c87b8d` | Hash matches the recorded device file. |
| `regdb.bin` | 19,348 bytes | `cb0eb41653dea5dd3766bc6766e666dfd3c15653ab596b8a5324056b36327b8e` | Hash matches the recorded device file. |

This confirms the online package contains exact copies of the recorded board-data and regulatory files, but its WLAN DSP firmware is a newer/different build and is not a substitute for the installed -1-14 firmware. The mirror listing did not include the exact installed `U1TFS34.100-35-14-1-14` archive. The online -1-21 candidate still does not identify the host `fw-api` commit or establish raw-TX support. The archive was not downloaded in full; extracted files were temporary and no device or repository firmware binaries were changed.

## Public vendor-source extract search — 2026-12-14

The public Motorola QCACLD source branch is also mirrored at https://github.com/thecapibara/vendor-qcom-opensource-wlan-qcacld-3.0/tree/android-14-release-u1tf34.100-35-5-3-1, commit `ec0b37417c4c10ca6ce4ab7da5b499623b821275`. Its `api` and `cmn` entries are symbolic links to sibling `../fw-api` and `../qca-wifi-host-cmn` repositories; those dependencies are not included in that source extract.

A community SM6225 modules aggregate contains a FW-API tree at https://github.com/naf419/android_kernel_motorola_sm6225-5.15-modules/tree/lineage-24.0/qcom/opensource/wlan/fw-api. The `fw/htt.h` history identifies its API source as Qualcomm CodeLinaro KAILUA imports, including merge commit `f347b319f0e646edb2c52c0502644937e7f88e4f` (`LA.VENDOR.13.2.0.r1-27000-KAILUA.QSSI16.0`). This is a comparative source extract, not a Motorola U1TFS dependency pin.

The public Motorola FW-API repository has no U1TF/U1TFS/Fogona branch or tag, and public searches found no U1TFS manifest entry pinning another FW-API commit. Thus, these source extracts provide inspectable API candidates but do not recover the exact host FW-API revision for the installed module.

## What is still required to call the contract exact

1. Recover the original U1TFS `.repo/manifest.xml`, `repo manifest -r`, CI dependency lock, or build workspace pin for `vendor-qcom-opensource-wlan-fw-api`.
2. Recover the actual Fogona kernel/WLAN defconfig or generated config proving `CONFIG_HTT_PADDR64` and the relevant LL datapath flags.
3. Capture the WLAN firmware ready/version event at boot, including the negotiated HTT/WMI versions, and confirm which Fogona BDF was loaded.
4. Match the running `wlan` module image to the on-disk module despite the vermagic discrepancy.
5. Only after those checks, freeze the exact host/firmware ABI contract for a monitor-vdev TX patch.

## Status

- Exact U1TFS firmware-API commit: **not recovered**.
- Raw HTT descriptor semantics: **recovered from three nearby Motorola Android 14 API branches and consistent with the installed legacy OL binary**.
- Exact active descriptor pointer-width setting: **not yet proven**.
- On-disk WLAN firmware build string: **recovered**.
- Runtime firmware API/HTT version and active BDF: **not yet captured**.
- No driver/firmware files changed; no module install/reload, build, flash, reboot, or RF TX test performed.
