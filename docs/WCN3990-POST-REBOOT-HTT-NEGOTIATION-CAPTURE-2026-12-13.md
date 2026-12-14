# WCN3990 Post-Reboot Negotiation Capture — 2026-12-13

## Capture result

The user confirmed the controlled reboot completed. The one-shot Magisk `service.d` capture ran after startup and removed itself. New boot ID in capture: `5f0745c6-eae0-44f0-b4fa-f259bdcd7e7e`.

Captured files on device:
- `/data/local/tmp/wcn3990-htt-boot-capture.txt`
  - SHA-256: `d2f74c5fb612a3498d2b806cb57d1bb607537db4c8ca78bd3b4cab00b5e924ff`
- `/data/local/tmp/wcn3990-htt-boot-capture.txt.logcat`
  - SHA-256: `feae51612c36d28161eee629d10a2a603238480515b08979967eaf0015e9dd02`

Capture completed with WLAN module live. Kernel: `5.15.167-android13-8-00004-gc45ba1d7a722-ab13116688`; module SCM version: `g1cf1a5c7cecc`.

## Runtime firmware and board identity

The runtime sysfs identity is:

`FW:3.2.4.0.32767.0 HW:WCN3990 Board version: 23 Ref design id: 0 Customer id: 0 Project id: 0 Board Data Rev: 4`

The kernel's WMA service-ready log independently reports:

- Firmware build version: `3248ffff`
- Board id: `0`
- Board version fields: `23 0 0 0 4`

This confirms the WMI service-ready path completed and the board identity agrees with the sysfs report.

## Firmware ABI INIT_CMD record

The kernel log contains:

`copy_fw_abi_version_tlv: INIT_CMD version: 1, 0, 0x5f414351, 0x4c4d, 0x0, 0x0`

This is the firmware ABI version tuple copied from the WMI INIT_CMD/ready TLV path. It is useful additional runtime evidence, but it is **not** the HTT VERSION_CONF major/minor tuple and must not be mislabeled as HTT.

## HTT VERSION_CONF result

The full captured kernel ring buffer and filtered logcat were searched for HTT version confirmation records, `target uses`, HTT major/minor, and VERSION_CONF-related text.

No record containing the target's negotiated HTT major/minor values was present. The capture does include normal HTT initialization messages (including `htt_h2t_rx_ring_cfg_msg_ll`) but those do not report the protocol version.

Therefore:

- Firmware runtime identity: **captured**.
- WMI service-ready firmware build and board tuple: **captured**.
- WMI INIT_CMD ABI tuple: **captured**.
- HTT VERSION_REQ/VERSION_CONF exchange: source path previously confirmed.
- Actual negotiated HTT major/minor: **still not captured**.

## Safety and cleanup

The capture script was installed as a one-shot Magisk service script, ran, and self-deleted. No driver module was changed or reloaded. No firmware image, BDF, kernel, or partition was modified. No packet transmission test was performed. The two capture files remain in `/data/local/tmp/` for further inspection.

## Next evidence needed

The exact negotiated HTT values require one of:

1. a matching diagnostic-only driver build that logs the existing `pdev->tgt_ver.major/minor` fields after VERSION_CONF handling; or
2. a vendor-supported diagnostic trace path that exposes the VERSION_CONF event.

Do not treat the WMI INIT_CMD tuple above as an HTT version substitute.
