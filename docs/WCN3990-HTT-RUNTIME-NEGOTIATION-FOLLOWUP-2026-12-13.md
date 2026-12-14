# WCN3990 HTT Runtime Negotiation Follow-up — 2026-12-13

## Scope

Follow-up inspection of the Moto G Play 2024 / Fogona running WLAN stack. This report distinguishes (a) the compiled HTT descriptor layout, (b) WMI-reported firmware identity, and (c) the separately negotiated HTT protocol version.

## Live-device observations

Captured from the rooted device without changing driver state:

- Kernel: `5.15.167-android13-8-00004-gc45ba1d7a722-ab13116688`
- Loaded WLAN module SCM version: `g1cf1a5c7cecc`
- `/sys/kernel/wifi/wlan/fw/1/version`:
  `FW:3.2.4.0.32767.0 HW:WCN3990 Board version: 23 Ref design id: 0 Customer id: 0 Project id: 0 Board Data Rev: 4`
- `/sys/module/wlan/parameters/fwpath` is empty.
- `/sys/module/wlan/parameters/qdf_log_dump_at_kernel_enable` reads `Y`; this is a setting, not evidence that the historical HTT handshake was retained.
- `dmesg` contains no HTT version-confirmation record in the available buffer.
- `/sys/kernel/tracing/instances/wifi/tracing_on` is `0`; its trace buffer is empty.
- Available ftrace filter functions contain no WLAN/HTT entries. No usable in-place function tracepoint was exposed by this kernel configuration.

No module reload, firmware command, tracing configuration change, reboot, partition write, or RF transmission test was performed.

## Source trace

In the checked-out QCACLD source:

1. `core/dp/htt/htt_h2t.c` builds an HTT H2T message whose type is `HTT_H2T_MSG_TYPE_VERSION_REQ`, then sends it through HTC.
2. `core/dp/htt/htt_t2h.c` handles `HTT_T2H_MSG_TYPE_VERSION_CONF`.
3. The handler extracts `HTT_VER_CONF_MAJOR_GET(*msg_word)` and `HTT_VER_CONF_MINOR_GET(*msg_word)` into `pdev->tgt_ver.major/minor`.
4. It logs both target and host versions, asserts that the major versions match, and warns if minor versions differ.

The source tree does not contain the matching firmware-API header checkout that defines the version-field macros and `HTT_CURRENT_VERSION_MAJOR/MINOR`; searches in the two available source checkouts found the call sites but not those definitions. Therefore this source audit establishes the negotiation mechanism and compatibility policy, not the actual negotiated values.

## Descriptor-width finding

The prior binary disassembly audit identified the 64-bit HTT descriptor layout in the installed module: peer/channel metadata is stored at descriptor offset `0x10`, matching the 64-bit fragment-address layout (peer/channel metadata at byte 16), rather than the 32-bit layout (byte 12).

This is a compiled descriptor-format conclusion. It does not establish that DMA mappings actually exceed 4 GiB, and it is not a substitute for the missing original U1TFS build configuration or exact firmware-API revision.

## What is still needed

The live target's HTT major/minor values are not exposed by the observed sysfs interface. The ordinary logs and tracing buffer do not retain the VERSION_CONF event, and this kernel exposes no usable ftrace function filters for the WLAN module.

A safe next method is a diagnostic-only build of the exact matching driver that records `pdev->tgt_ver.major/minor` immediately after the existing VERSION_CONF handler stores them, plus the compiled host version constants. That build must be matched to the exact kernel/module ABI and tested separately; it must not be installed over the production module merely to obtain these values. Alternatively, a vendor-supported QDF/HTT trace facility that captures the existing event can be used if its interface is recovered.

## Status

- Compiled HTT descriptor layout: **64-bit layout confirmed by binary layout evidence**.
- WMI firmware/board identity: **captured at runtime**.
- HTT VERSION_REQ/VERSION_CONF mechanism: **confirmed in source**.
- Actual negotiated HTT major/minor: **not captured**.
- Exact U1TFS firmware-API source revision: **still unresolved**.
- Device remains unmodified by this investigation.
