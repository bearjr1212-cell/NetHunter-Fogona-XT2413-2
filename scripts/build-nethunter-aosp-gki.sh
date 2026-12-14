#!/usr/bin/env bash
set -euo pipefail

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
KERNEL_SRC=${1:?Usage: $0 /path/to/Motorola/kernel-msm-5.15.167 [output-dir]}
OUT=${2:-"$ROOT/out-fogona-aosp-gki"}
CLANG_BIN=${CLANG_BIN:-"$HOME/android/toolchains/clang-r450784e/bin"}
JOBS=${JOBS:-1}
DEVICE_LOCALVERSION='-android13-8-00004-gc45ba1d7a722-ab13116688'
EXPECTED_RELEASE="5.15.167${DEVICE_LOCALVERSION}"

fail() { echo "FAIL: $*" >&2; exit 1; }

[[ -f "$KERNEL_SRC/Makefile" ]] || fail "kernel source Makefile not found: $KERNEL_SRC"
[[ -x "$CLANG_BIN/clang" ]] || fail "AOSP clang-r450784e not found: $CLANG_BIN/clang"
[[ -f "$ROOT/config/stock-fogona-running.config" ]] || fail "stock Fogona config missing"
[[ -f "$ROOT/config/nethunter-fogona-aosp-gki.config.fragment" ]] || fail "reconciled NetHunter fragment missing"
[[ -f "$KERNEL_SRC/arch/arm64/configs/vendor/bengal_GKI.config" ]] || fail "Motorola Bengal GKI fragment missing"
[[ -f "$KERNEL_SRC/arch/arm64/configs/vendor/ext_config/moto-bengal-fogona.config" ]] || fail "Motorola Fogona fragment missing"

[[ "$(uname -m)" == x86_64 ]] || fail "use an x86_64 Linux build host for the pinned Motorola toolchain"
clang_version=$("$CLANG_BIN/clang" --version | head -1)
# AOSP prebuilts publish only the 'd' iteration of build 450784 at
# android-13.0.0_r82..r84 (no clang-r450784e dir exists upstream);
# accept any 450784 iteration (same LLVM 14.0.7 build).
[[ "$clang_version" == *r450784* ]] || fail "wrong clang; expected r450784x (14.0.7), got: $clang_version"

read -r mem_kb < <(awk '/MemTotal/ {print $2}' /proc/meminfo)
(( mem_kb >= 8000000 )) || fail "at least 8 GiB RAM required; detected $((mem_kb / 1024)) MiB"
free_kb=$(df -Pk "$ROOT" | awk 'NR==2 {print $4}')
(( free_kb >= 20000000 )) || fail "at least 20 GiB free disk space required"

for tool in make python3 bc bison flex perl; do command -v "$tool" >/dev/null || fail "missing host tool: $tool"; done
[[ "$JOBS" =~ ^[1-9][0-9]*$ ]] || fail "JOBS must be a positive integer"

mkdir -p "$OUT" "$ROOT/dist"
export PATH="$CLANG_BIN:$PATH"
export ARCH=arm64 SUBARCH=arm64
export LLVM=1 LLVM_IAS=1
export CC="$CLANG_BIN/clang"
export LOCALVERSION="$DEVICE_LOCALVERSION"
export KBUILD_BUILD_USER=nethunter
export KBUILD_BUILD_HOST=fogona-build
export KCFLAGS="${KCFLAGS:+$KCFLAGS }-pipe"

cp "$ROOT/config/stock-fogona-running.config" "$OUT/.config"
(
  cd "$OUT"
  "$KERNEL_SRC/scripts/kconfig/merge_config.sh" -m -O "$OUT" \
    "$OUT/.config" \
    "$KERNEL_SRC/arch/arm64/configs/vendor/bengal_GKI.config" \
    "$KERNEL_SRC/arch/arm64/configs/vendor/ext_config/moto-bengal-fogona.config" \
    "$ROOT/config/nethunter-fogona-aosp-gki.config.fragment"
)

make -C "$KERNEL_SRC" O="$OUT" ARCH=arm64 LLVM=1 LLVM_IAS=1 CC="$CC" olddefconfig
release=$(make -s -C "$KERNEL_SRC" O="$OUT" ARCH=arm64 LLVM=1 LLVM_IAS=1 CC="$CC" kernelrelease)
[[ "$release" == "$EXPECTED_RELEASE" ]] || fail "release mismatch: expected $EXPECTED_RELEASE, got $release"

grep -q '^CONFIG_MODVERSIONS=y$' "$OUT/.config" || fail "CONFIG_MODVERSIONS must remain enabled"
grep -q '^CONFIG_MODULES=y$' "$OUT/.config" || fail "CONFIG_MODULES must remain enabled"
grep -q '^CONFIG_CFI_CLANG=y$' "$OUT/.config" || fail "CFI hardening unexpectedly disabled"
grep -q '^CONFIG_LTO_CLANG=y$' "$OUT/.config" || fail "LTO unexpectedly disabled"

# WLAN_PROFILE selects the QCACLD defconfig (configs/<profile>_defconfig;
# blair_gki_wlan for Fogona/Bengal); make command-line vars override the
# Kbuild default (default profile).
make -C "$KERNEL_SRC" O="$OUT" ARCH=arm64 LLVM=1 LLVM_IAS=1 CC="$CC" \
  WLAN_PROFILE=blair_gki_wlan \
  -j"$JOBS" Image.gz Image.lz4 modules
make -C "$KERNEL_SRC" O="$OUT" ARCH=arm64 LLVM=1 LLVM_IAS=1 CC="$CC" \
  INSTALL_MOD_PATH="$OUT/modules" modules_install

[[ -s "$OUT/arch/arm64/boot/Image.gz" ]] || fail "Image.gz missing"
[[ -s "$OUT/arch/arm64/boot/Image.lz4" ]] || fail "Image.lz4 missing"
[[ -d "$OUT/modules/lib/modules/$release" ]] || fail "installed module directory missing"

cp "$OUT/arch/arm64/boot/Image.gz" "$ROOT/dist/"
cp "$OUT/arch/arm64/boot/Image.lz4" "$ROOT/dist/"
cp "$OUT/.config" "$ROOT/dist/fogona-nethunter.config"
python3 "$ROOT/scripts/package-fogona-flash-image.py" \
  "$OUT/arch/arm64/boot/Image.gz" \
  "$ROOT/boot-nethunter-v0.img" \
  "$ROOT/dist/boot-nethunter-${release}.img"
mkdir -p "$ROOT/dist/modules/lib/modules"
cp -a "$OUT/modules/lib/modules/$release" "$ROOT/dist/modules/lib/modules/"
cp "$KERNEL_SRC/Makefile" "$OUT/source-Makefile.snapshot"
(
  cd "$ROOT/dist"
  sha256sum Image.gz Image.lz4 fogona-nethunter.config > SHA256SUMS
  sha256sum boot-nethunter-"${release}".img >> SHA256SUMS
  find modules -type f -print0 | sort -z | xargs -0 sha256sum >> SHA256SUMS
  tar -czf "fogona-nethunter-${release}.tar.gz" \
    Image.gz Image.lz4 fogona-nethunter.config boot-nethunter-"${release}".img modules SHA256SUMS
)

echo "BUILD COMPLETE: $release"
echo "Artifacts: $ROOT/dist/fogona-nethunter-${release}.tar.gz"
echo "No flashing or reboot is performed by this script."
