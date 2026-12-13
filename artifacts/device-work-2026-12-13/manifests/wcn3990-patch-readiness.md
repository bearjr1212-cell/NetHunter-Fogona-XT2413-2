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
