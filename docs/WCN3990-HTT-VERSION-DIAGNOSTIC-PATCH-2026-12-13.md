# WCN3990 HTT VERSION_CONF diagnostic patch

Date: 2026-12-13

## Exact insertion point

QCACLD source checkout: `MotorolaMobilityLLC/vendor-qcom-opensource-wlan-qcacld-3.0`

Branch: `android-14-release-u1tf34.100-35-5-3-1`

Commit: `ec0b37417c4c10ca6ce4ab7da5b499623b821275`

File: `core/dp/htt/htt_t2h.c`

Handler: `htt_t2h_lp_msg_handler()` → `HTT_T2H_MSG_TYPE_VERSION_CONF`.

The diagnostic is inserted immediately after the handler stores `pdev->tgt_ver.major` and `.minor`. It logs:

- target major/minor from the stored `pdev->tgt_ver` fields;
- host major/minor from `HTT_CURRENT_VERSION_MAJOR/MINOR`;
- the raw 32-bit VERSION_CONF message word.

The line is guarded by `CONFIG_HTT_VERSION_DIAGNOSTIC` and uses `pr_info()` to avoid the QDF trace-level filtering that obscured the existing informational log in the post-reboot capture.

## Patch

`patches/0001-htt-version-confirmation-diagnostic.patch`

Apply to the exact QCACLD commit above:

```sh
git checkout ec0b37417c4c10ca6ce4ab7da5b499623b821275
git apply /path/to/0001-htt-version-confirmation-diagnostic.patch
git diff --check
```

For an external module build, enable the diagnostic with the kernel build flag:

```sh
make -C "$KERNEL_SRC" M="$QCACLD_SRC" modules \
  CONFIG_QCA_CLD_WLAN=m CONFIG_QCA_WIFI_ISOC=0 CONFIG_QCA_WIFI_2_0=1 \
  KCFLAGS=-DCONFIG_HTT_VERSION_DIAGNOSTIC
```

Use the exact kernel output tree/config, matching FW-API headers, host-common checkout, Android platform headers, Clang/toolchain and module configuration from the target build. Do not use the running phone's installed production module as the diagnostic artifact.

## Build blocker / current status

The patch was applied to the phone's source checkout and `git diff --check` passed. It has **not** been compiled or installed, and no target HTT version has yet been read.

On 2026-12-14, the same guarded logging block was applied to the repository's archived QCACLD research tree at `artifacts/device-work-2026-12-13/wcn3990-research/motorola-qcacld-u1tf/tree/core/dp/htt/htt_t2h.c`. The repository `git diff --check` passes. This copy also remains unbuilt; no device module or live radio state was changed.

The current QCACLD checkout's `api` symlink resolves to `/data/local/tmp/wlan-src/fw-api`, which is absent. The exact U1TFS FW-API revision remains unrecovered. No kernel source/output tree or `Module.symvers` is present in the phone workspace. The available Termux compiler is Clang 21.1.8, not the Motorola-pinned Clang 14 toolchain. The available host-common checkout `63afef9dbc71b180eddc3fc1349f639fdb8aceee` is one of two public commits carrying the same Change-ID; neither is proven to be the U1TFS manifest pin.

Consequently, building now would not be an ABI-matched diagnostic build. The host-common Change-ID also appears on two different public commits, so the recorded `63afef9dbc71b180eddc3fc1349f639fdb8aceee` checkout is only one candidate, not an exact manifest match. Do not install this module on the live device. Retrieve the kernel log with:

```sh
su -c 'dmesg | grep WCN3990_HTT_VERSION_DIAG'
```

Expected record format:

```text
WCN3990_HTT_VERSION_DIAG: target=M.m host=H.h msg=0x........
```

The `target=M.m` values are the requested negotiated values, read directly from the stored fields. The raw message word allows independent verification of the field extraction.

## Safety boundary

This is logging-only instrumentation. It does not alter the VERSION_REQ/VERSION_CONF exchange, descriptor layout, TX path, firmware, BDF, or RF behavior. No module reload, firmware write, flash, or RF transmission was performed.

## Follow-up dependency recovery check

A direct `git ls-remote --heads --tags` inventory was run against Motorola's public FW-API and host-common repositories. Neither repository publishes a U1TFS/U1TF-named branch or tag matching this build family. The kernel tag itself is published as `MMI-U1TFS34.100-35-14-1-2` at `7da1520cc94600228fe45edf6cacf5a44436308b`, but the FW-API repository does not expose a corresponding ref.

Three nearby Android 14 FW-API branches were cloned for comparison:

| Branch | Commit | `fw/htt.h` SHA-256 | Host HTT version |
|---|---|---|---|
| `android-14-release-u1rd34.80-40` | `46e2fa2d6d946266ae4a9eacc76f5b56ccba3363` | `0dbf03f3fd666799b5fc7a488cbf0e93c4ceb0bdbd6dbb24bf3073f788657f1b` | 3.129 |
| `android-14-release-u1tr34.8-19-11` | `65f022dc4d90ef4360886175fdf87a3b38ae9acb` | `b91ea6aea7ba4f54c76ed0975556402d6038139d430160be9dc4dc81a79d237e` | 3.126 |
| `android-14-release-u1sq34.52-21-1` | `6462d09260b09d9d145c29c8997be5d3a2c5645d` | `e1ed923dbf5e7c9efb3c5c77a7745e0e5aa3dfaf19792c4c4c38cf9a1f338a0b` | 3.128 |

All three candidate headers define the VERSION_CONF major field in bits 23:16 and minor field in bits 15:8, using the same masks/shifts. However, their `HTT_CURRENT_VERSION_MINOR` values differ (126, 128, 129). This demonstrates why selecting a nearby header by Android version or device family would not establish the host-side HTT version compiled into the U1TFS driver. None of these candidates is adopted as the U1TFS dependency.

The host-common repository likewise has no U1TFS/U1TF-named public ref. Its previously identified exact SCM Change-ID match remains the U1TGN branch commit, not proof of the U1TFS manifest pin.

A GitHub contents lookup for `drivers/staging/fw-api/fw/htt.h` at the U1TFS kernel tag returned 404, so the FW-API source is not vendored at that path in the kernel repository.

## Current conclusion

The diagnostic insertion is ready, but compiling it correctly still requires the matching FW-API source, kernel build output/config and pinned Clang toolchain. The actual runtime target HTT version remains unknown. Do not substitute 3.126, 3.128 or 3.129 as the target value; those are candidate **host compile-time** versions from unrelated branches, not runtime measurements.
