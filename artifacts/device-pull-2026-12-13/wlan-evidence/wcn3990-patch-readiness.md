# WCN3990 patch readiness — decision gate

Confirmed target: internal Qualcomm WCN3990 / QCACLD 3.0 on Fogona.

No patch is being applied to the active module or calibration firmware yet. The exact Motorola QCACLD source revision and dependent host-common/fw-api source are absent from the local checkout. The public Motorola QCACLD repository's displayed default branch is an old Nougat branch and cannot be assumed ABI-compatible.

Before driver changes:
1. Obtain the matching QCACLD 3.0, qca-wifi-host-cmn, wlan-fw-api, and wlan-platform source revisions for the device build.
2. Match the Android 13 5.15.167 kernel build inputs and module symbol CRCs.
3. Validate the Android GKI protected/export symbol sets and signing flow.
4. Make changes in a separate source branch and build an isolated module package.
5. Compare the new module's exported/imported symbols and firmware ABI with the currently loaded module.
6. Preserve the current vendor modules and board firmware for rollback.

Potential NetHunter objective (if selected): investigate WCN3990 monitor-mode and packet-injection support in the QCACLD 3.0 host driver. Do not assume generic mac80211 driver settings enable this on the Qualcomm firmware stack.

Runtime evidence:
- A `phy0` wiphy is exposed by the vendor driver.
- Binary strings confirm monitor-mode entry/exit code and WMI management-frame injection code.
- The same module reports that adding a monitor interface is unsupported and that its injection path supports management frames only. Full raw data injection is not established.
- No runtime test was run because `iw`/aircrack-ng tools are absent, and the Wi-Fi interface was not reconfigured.

## Checklist status — 2026-12-14

1. **Matching WLAN source revisions — unresolved.** The public QCACLD (`ec0b37417c4c10ca6ce4ab7da5b499623b821275`) and WLAN-platform (`35b04fa7f9772b243c379ea6aa1b53c08d4be3b3`) U1TF branch heads are nearby candidates, not proven U1TFS `-1-14` pins. The installed `cmn:` Change-ID occurs on at least two public host-common commits, `3e62b8084b54069be7d208fa7638d1114cebce55` and `63afef9dbc71b180eddc3fc1349f639fdb8aceee`; the matching FW-API revision is unavailable.
2. **Kernel/KMI comparison — partial.** The available `-1-2` kernel candidate shares Linux `5.15.167` with the device, but no exact `-1-14` build output, `Module.symvers`, or pinned source manifest is available. Existing comparisons show 191 matching `cfg80211.ko` GKI CRCs and 366 matching `qca_cld3_wlan.ko` GKI CRCs, with no mismatches in those listed symbols; 81 WLAN imports remain outside the compared GKI ABI set.
3. **GKI export/protected-symbol and signing validation — partial.** The available source only supports a reconstructed 2,799-symbol whitelist, not the exact generated `-1-14` list. The captured live config has `CONFIG_MODULE_SIG_PROTECT=y`, `CONFIG_MODULE_SIG_ALL=y`, and `CONFIG_MODULE_SIG_FORCE` unset; the candidate config differs (`CONFIG_MODULE_SIG_ALL=n`). Exact protected/export lists and target signing inputs are not available.
4. **Separate source branch and isolated module package — not performed.** No driver changes or module build were made; exact dependencies, build output, and pinned Clang r450784e are missing. No raw-frame injection module is being built or packaged.
5. **New-versus-loaded module comparison — blocked.** There is no new module to compare. The inspected on-disk WLAN module reports vermagic `5.15.185-12424-gae34a7a07628`, unlike the running `5.15.167` kernel; its byte identity with the loaded module is not proven. The runtime HTT negotiation values are also unavailable.
6. **Rollback preservation — partially evidenced.** Device-local hashes are recorded for boot partitions and WLAN firmware/board data, and no active files were changed. Those binary backups are not present in this checkout; a separate rollback copy of the vendor WLAN module was not independently verified here.

**Disposition:** static provenance and compatibility evidence only. Do not build, package, replace, or load a WLAN module until the exact source/dependency and kernel ABI inputs are recovered.
