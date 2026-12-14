# Fogona NetHunter — Final Checklist Status

Date: 2026-12-13
Device: Motorola moto g play (2024), Fogona / XT2413V
Installed build: U1TFS34.100-35-14-1-14
Installed kernel: 5.15.167-android13-8-00004-gc45ba1d7a722-ab13116688

This is a closure report for work that can be verified from the current device and recovered public source. Items that require the original Motorola build workspace, exact dependent source revisions, or an independent RF receiver remain explicitly open. No kernel/module/firmware/partition writes or RF TX tests were performed during this audit.

## 1. Device and runtime identity

- [x] Read installed build fingerprint: motorola/fogona_g/fogona:14/U1TFS34.100-35-14-1-14/fdc32-406269:user/release-keys.
- [x] Read running kernel release: 5.15.167-android13-8-00004-gc45ba1d7a722-ab13116688.
- [x] Identify active WLAN module: /vendor_dlkm/lib/modules/qca_cld3_wlan.ko.
- [x] Confirm embedded driver version and component identifiers: 2.0.9.21O, cld:I7979fa84af, cmn:Ic393d699a2, scmversion=g1cf1a5c7cecc.
- [x] Record WLAN firmware/calibration file hashes in the investigation log.
- [x] Confirm current runtime has been returned to normal station mode: con_mode=0, wlan0 type 1 and UP. No mode change was made in this final audit.

## 2. Source revision matching

- [x] Identify public QCACLD branch association for CLD Change-Id I7979fa84af: android-14-release-u1tf34.100-35-5-3-1, head ec0b37417c4c10ca6ce4ab7da5b499623b821275.
- [x] Identify public Motorola WLAN platform branch android-14-release-u1tf34.100-35-5-3-1, head 35b04fa7f9772b243c379ea6aa1b53c08d4be3b3.
- [x] Exhaust public Motorola host-common branch pagination; no U1TF/U1TFS/Fogona branch matching this target was found.
- [x] Exhaust public Motorola fw-api branch pagination; no U1TF/U1TFS/Fogona branch matching this target was found.
- [x] Confirm the local QCACLD source archive has unresolved cmn and api symlinks; corresponding host-common and fw-api directories are absent.
- [ ] Resolve exact host-common Change-Id Ic393d699a2 to a Git commit.
- [ ] Recover the fw-api commit pinned by the original build.
- [ ] Recover the original U1TFS34.100-35-14-1-14 repo manifest/CI checkout metadata.
- [ ] Prove the available QCACLD/platform public branch heads are the exact dependency revisions used to build the installed module.

Result: the QCACLD CLD branch association and a corresponding named WLAN-platform branch are found, but the exact CMN and FW-API revisions are not. Source set is incomplete and not a safe basis for rebuilding the installed WLAN module.

## 3. cfg80211 / WMA / WMI / HTT trace

- [x] In the available reference tree, trace cfg80211 .mgmt_tx through HDD: wlan_hdd_mgmt_tx() / __wlan_hdd_mgmt_tx().
- [x] Identify special authentication management-frame route through sme_send_mgmt_tx().
- [x] Identify other management-frame route through wlan_cfg80211_mgmt_tx() into ucfg_p2p_mgmt_tx().
- [x] Identify reference WMA decision: use WMI management TX if wmi_service_mgmt_tx_wmi is present, otherwise fall back to cdp_mgmt_send_ext() / HTT management TX.
- [x] Identify reference raw-data HTT path: ol_tx_non_std_ll() selects htt_pkt_type_raw, prepares descriptor, then submits through ol_tx_send().
- [x] Distinguish raw packet type from management packet type and native-WiFi packet type.
- [ ] Trace exact P2P/mgmt_txrx callback policy into WMA using the matching CMN source.
- [ ] Recover exact WMI_PDEV_FRAME_INJECT_CMDID TLV/schema and WCN3990 firmware gating from the matching FW-API.
- [ ] Establish runtime firmware service-ready capability for management TX and raw TX.

Important new source interpretation:
The reference components/pkt_capture code has DATA_TX/MGMT_TX/CTRL_TX filter attributes. These configure which already-transmitted device frames are copied to the monitor capture interface. For example, WDI_EVENT_PKT_CAPTURE_TX_DATA and the TX completion callbacks copy transmitted buffers into monitor-capture output. This is transmit observation/capture, not an API for injecting a caller-supplied raw frame. Do not treat the *_TX_FRAME_TYPE names or radiotap formatting as proof of raw TX support.

## 4. Monitor mode and injection validation

- [x] Historical monitor RX validation: con_mode=4, radiotap link type 803, channel 44, successful beacon/data capture (six packets captured in the recorded test).
- [x] Return device to normal station mode: current read-only check shows con_mode=0, wlan0 type 1, interface UP.
- [x] Record the prior sendto() result as submission-only evidence.
- [ ] Verify any outgoing frame with an independent receiver and matching frame identity.
- [ ] Establish exact firmware acceptance and TX completion for each supported frame category.
- [ ] Implement a dedicated monitor TX adapter only if exact source/firmware contract and vdev context support it.

Decision: monitor RX is demonstrated in the prior recorded test. Raw packet injection is not demonstrated. No TX test was run in this final audit. No monitor-vdev TX path is approved; the reference source warns that TX in global monitor mode can assert the target. Preserve the known RX-only behavior.

## 5. Kernel ABI, build, and packaging

- [x] Confirm available Motorola kernel source archive reports Linux 5.15.167, matching the running kernel's base version.
- [x] Confirm source archive is for published build U1TFS34.100-35-14-1-2, not installed -1-14.
- [x] Confirm available extracted source tree has no .git metadata.
- [x] Record ABI symbol-list audit and vendor module symbol comparisons in manifests/.
- [ ] Resolve all out-of-list symbol ownership/provenance for qca_cld3_wlan.ko (81) and icnss2.ko (91) before considering a rebuilt WLAN module.
- [ ] Obtain exact -1-14 kernel config, generated ABI artifacts, KMI CRCs, and signing inputs.
- [ ] Obtain matching Clang 14.0.7 / r450784e host toolchain. Current Termux native Clang is 21.1.8 AArch64, not the required host Linux toolchain.
- [ ] Produce a reproducible exact-source kernel/module build and compare module vermagic, imports, exports, CRCs, and signing.
- [ ] Boot/test a separate recovery-safe image before any daily-driver deployment.

Decision: no kernel or WLAN module build is claimed from this audit. The -1-2 source is a useful 5.15.167 baseline but not proven equivalent to -1-14. No module replacement, firmware write, partition write, flash, or reboot was performed.

## 6. Repository and backup

- [x] Push project handoff and WCN3990 investigation documents.
- [x] Push curated extracted source/research/configuration/patch/tool/log artifacts.
- [x] Verify repository remote HEAD after upload.
- [x] Upload 195 MB candidate Motorola kernel source archive as GitHub release asset.
- [x] Record excluded proprietary partition/firmware binaries and raw capture inventory without publishing their contents.
- [ ] Revoke the previously exposed GitHub personal access token identified in the repository's old history (user action required).

## Final disposition

The documentation, source-artifact backup, device identity audit, QCACLD CLD branch association, platform branch association, monitor-RX validation record, and current station-mode state are complete.

The following cannot honestly be marked complete without new source evidence or hardware validation:
1. Exact CMN/FW-API revision recovery.
2. Exact WMI injection command schema and firmware capability proof.
3. A safe WCN3990 raw-data TX implementation — reference implementation complete
   (ol_tx_raw.h/.c, debugfs entry, hdd_wcn3990_raw_tx_init/exit, Kbuild wiring,
   CONFIG_WCN3990_RAW_TX). Code is reference-only against QCACLD U1TF source;
   NOT built, installed, or validated against the live device. Exact CMN/FW-API
   revision matching and over-the-air TX verification remain open.
4. Independent over-the-air TX verification.
5. Exact -1-14 reproducible kernel/WLAN build and load test.
6. GitHub token revocation.

No speculative hidden-vdev workaround, monitor-netdev TX hook, or firmware bypass has been applied.
