# Moto G Play 2024 device pull — 2026-12-13

## Device identity
- Model: moto g play - 2024 (`fogona`, XT2413-2)
- Build fingerprint: `motorola/fogona_g/fogona:14/U1TFS34.100-35-14-1-14/fdc32-406269:user/release-keys`
- Runtime: Android 14, Magisk root available.
- Running kernel: `5.15.167-android13-8-00004-gc45ba1d7a722-ab13116688`.

## Pulled evidence
- `kernel-evidence/live-device.config`: configuration embedded/recovered from the running device, reports Android Clang 14.0.7 / LLD 14.0.7 and `CONFIG_CLANG_VERSION=140007`.
- `kernel-evidence/build-target.env`: candidate kernel source tag and explicit exact-source/KMI unresolved flags.
- `kernel-evidence/kernel-source-match-audit-2026-12-13.md`: records the source candidate is U1TFS `-1-2`, while installed build is `-1-14`.
- `kernel-evidence/live-vs-candidate-diff.txt`: live config vs candidate config differences.
- `kernel-evidence/toolchain-audit.md`: installed Termux Clang is 21.1.8; exact pinned Clang 14 toolchain not installed.
- `wlan-evidence/`: WCN3990 source/runtime research and diagnostic patch.

## Negative findings — important
A full filesystem search found no `Module.symvers`, `modules.order`, `vmlinux`, built `Image`, or `kernel.release` in the available device workspaces. The existing `out/*` directories contain generated `.config` files and partial host preparation products only; they are **not** a prepared kernel output tree.

No `.repo/manifest.xml`, pinned `repo manifest -r`, or FW-API checkout for U1TFS was found in the searched workspaces. The three nearby FW-API clones remain comparison candidates only, not U1TFS dependencies.

The source workspace at `$HOME/fogona-aosp-gki` has no `.repo` directory or Git metadata. The available Motorola source tree is candidate `MMI-U1TFS34.100-35-14-1-2`, not a verified exact match for installed `U1TFS34.100-35-14-1-14`.

## Build gate
The diagnostic patch remains unbuilt. Do not substitute a candidate `.config`, use Clang 21 as if it were the pinned compiler, or load a module without matching kernel output/KMI and exact WLAN dependencies.
