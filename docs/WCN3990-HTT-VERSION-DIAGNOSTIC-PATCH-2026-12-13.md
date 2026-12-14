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

The current QCACLD checkout's `api` symlink resolves to `/data/local/tmp/wlan-src/fw-api`, which is absent. The exact U1TFS FW-API revision remains unrecovered. No kernel source/output tree or `Module.symvers` is present in the phone workspace. The available Termux compiler is Clang 21.1.8, not the Motorola-pinned Clang 14 toolchain. The known host-common checkout is commit `63afef9dbc71b180eddc3fc1349f639fdb8aceee`, whose branch identity is U1TGN rather than a proven U1TFS manifest pin.

Consequently, building now would not be an ABI-matched diagnostic build. Do not install this module on the live device. Once the matching build inputs are recovered, build the diagnostic module in an isolated output directory, verify its vermagic/config and symbol versions against the target kernel, then load it only in a controlled test setup. Retrieve the kernel log with:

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
