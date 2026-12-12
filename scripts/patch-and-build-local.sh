#!/bin/bash
set -euo pipefail

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
SOURCE=${1:-/home/hilary/Stellaris.v4.5/Stellaris/mod/kernel-msm-MMI-U1TFS34.100-35-14-1-21}
OUT=${2:-"$ROOT/build-local"}
FRAGMENT="$ROOT/config/nethunter-fogona.config.fragment"

if [ ! -f "$SOURCE/Makefile" ] || [ ! -f "$FRAGMENT" ]; then
  echo "FAIL: source or fragment missing"
  exit 2
fi

mkdir -p "$OUT"
export ARCH=arm64
export SUBARCH=arm64
export CC="$HOME/android/toolchains/clang-r450784e/bin/clang"
export CLANG_TRIPLE=aarch64-linux-gnu-
export CROSS_COMPILE="$HOME/android/toolchains/aarch64-4.9/bin/aarch64-linux-android-"
export PATH="$HOME/android/toolchains/clang-r450784e/bin:$HOME/android/toolchains/aarch64-4.9/bin:$PATH"

cp "$ROOT/downloaded-web/config/stock-fogona.config" "$OUT/.config"
"$SOURCE/scripts/kconfig/merge_config.sh" -m -O "$OUT" \
  "$OUT/.config" "$FRAGMENT" >/dev/null
make -C "$SOURCE" O="$OUT" ARCH=arm64 LLVM=1 LLVM_IAS=1 CC="$CC" olddefconfig

release=$(make -s -C "$SOURCE" O="$OUT" ARCH=arm64 LLVM=1 LLVM_IAS=1 CC="$CC" kernelrelease)
if [[ "$release" != "5.15.185" ]] && [[ "$release" != "5.15.185-dirty" ]] && [[ "$release" != "5.15.185-nethunter-fogona" ]] && [[ "$release" != "5.15.185-nethunter-fogona+" ]]; then
  echo "FAIL: source kernelrelease is '$release', expected 5.15.185"
  exit 3
fi

# Check available memory, warn if low (kernel builds need ~4GB+)
avail_mem_kb=$(awk '/MemAvailable/ {print $2}' /proc/meminfo 2>/dev/null || echo 0)
if [ "$avail_mem_kb" -lt 4000000 ]; then
  echo "WARNING: Low memory (${avail_mem_kb}KB available). Build may fail with exit code 137 (OOM)."
  echo "Consider adding swap: sudo fallocate -l 8G /swapfile && sudo chmod 600 /swapfile && sudo mkswap /swapfile && sudo swapon /swapfile"
fi

MAX_BUILD_JOBS=${MAX_BUILD_JOBS:-1}
if ! [[ "$MAX_BUILD_JOBS" =~ ^[1-9][0-9]*$ ]]; then
  echo "FAIL: MAX_BUILD_JOBS must be a positive integer"
  exit 2
fi

BUILD_JOBS=${JOBS:-$MAX_BUILD_JOBS}
if ! [[ "$BUILD_JOBS" =~ ^[1-9][0-9]*$ ]]; then
  echo "FAIL: JOBS must be a positive integer"
  exit 2
fi
if [ "$BUILD_JOBS" -gt "$MAX_BUILD_JOBS" ]; then
  BUILD_JOBS=$MAX_BUILD_JOBS
fi

export KBUILD_BUILD_TIMESTAMP="$(date -u +'%Y-%m-%d %H:%M:%S')"
export KBUILD_BUILD_USER="builder"
export KBUILD_BUILD_HOST="buildhost"

# Disable LTO to avoid OOM (error 137) during final link
# Use standard ld (not ld.lld) to avoid BTF/stack-protector issues
export KBUILD_LTO=0
# export LD=ld.lld

# Disable stack protector to avoid __stack_chk_guard undefined
export KCFLAGS="-pipe -fno-stack-protector"

nice -n 19 ionice -c 3 \
  make -C "$SOURCE" O="$OUT" ARCH=arm64 LLVM=1 LLVM_IAS=1 CC="$CC" \
  -j"$BUILD_JOBS" \
  KCFLAGS="-pipe -fno-stack-protector" \
  Image modules

make -C "$SOURCE" O="$OUT" ARCH=arm64 LLVM=1 LLVM_IAS=1 CC="$CC" INSTALL_MOD_PATH="$OUT/modules" modules_install
rm -f "$OUT/modules/lib/modules"/*/source "$OUT/modules/lib/modules"/*/build

echo "$release" > "$OUT/LOCAL-SOURCE-RELEASE"
echo "Built Motorola tag MMI-U1TFS34.100-35-14-1-21 at release $release."
