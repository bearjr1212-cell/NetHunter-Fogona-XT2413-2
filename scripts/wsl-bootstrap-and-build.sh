#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "$0")/.." && pwd)"
WORK="${Fogona_WORK:-$HOME/fogona-build}"
KERNEL_SRC="${KERNEL_SRC:-$WORK/kernel-msm}"
SOURCE_TAG="MMI-U1TFS34.100-35-14-1-2"
SOURCE_COMMIT="27137600953280abe97f7ee5632ae17ffbfdd7a7"
SOURCE_URL="https://github.com/MotorolaMobilityLLC/kernel-msm.git"
TOOLCHAIN_DIR="${CLANG_BIN:-$HOME/android/toolchains/clang-r450784e/bin}"
TOOLCHAIN_REPO="https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86"
fail() { echo "ERROR: $*" >&2; exit 1; }
need() { command -v "$1" >/dev/null 2>&1 || fail "Missing command '$1'."; }
for tool in git curl tar python3 make; do need "$tool"; done
mkdir -p "$WORK" "$(dirname "$TOOLCHAIN_DIR")"
echo "== Installing Linux build dependencies =="
sudo apt-get update
sudo apt-get install -y bc bison build-essential ccache curl flex git libelf-dev libssl-dev lz4 pahole perl python3 rsync unzip zip zstd
if [[ ! -d "$KERNEL_SRC/.git" ]]; then
  if [[ -e "$KERNEL_SRC" ]]; then fail "Kernel source path exists but is not a Git checkout: $KERNEL_SRC"; fi
  echo "== Fetching Motorola source candidate $SOURCE_TAG =="
  git clone --depth 1 --branch "$SOURCE_TAG" "$SOURCE_URL" "$KERNEL_SRC"
fi
actual_source_commit="$(git -C "$KERNEL_SRC" rev-parse HEAD)"
[[ "$actual_source_commit" == "$SOURCE_COMMIT" ]] || fail "wrong Motorola source commit: expected $SOURCE_COMMIT, got $actual_source_commit"
[[ -f "$KERNEL_SRC/Makefile" ]] || fail "kernel Makefile missing from pinned source checkout"
if [[ ! -x "$TOOLCHAIN_DIR/clang" ]]; then
  echo "== Fetching AOSP Clang r450784e =="
  TOOLCHAIN_CHECKOUT="$(dirname "$TOOLCHAIN_DIR")/clang-r450784e-checkout"
  if [[ ! -d "$TOOLCHAIN_CHECKOUT/.git" ]]; then git clone --filter=blob:none --no-checkout "$TOOLCHAIN_REPO" "$TOOLCHAIN_CHECKOUT"; fi
  git -C "$TOOLCHAIN_CHECKOUT" fetch --depth 1 origin refs/tags/android-13.0.0_r82
  git -C "$TOOLCHAIN_CHECKOUT" checkout --detach FETCH_HEAD
  if [[ -x "$TOOLCHAIN_CHECKOUT/clang-r450784e/bin/clang" ]]; then
    ln -sfn "$TOOLCHAIN_CHECKOUT/clang-r450784e/bin" "$TOOLCHAIN_DIR"
  elif [[ -x "$TOOLCHAIN_CHECKOUT/bin/clang" ]]; then
    ln -sfn "$TOOLCHAIN_CHECKOUT/bin" "$TOOLCHAIN_DIR"
  else
    fail "Compiler layout differs from expected. Inspect $TOOLCHAIN_CHECKOUT and set CLANG_BIN."
  fi
fi
export CLANG_BIN="$TOOLCHAIN_DIR"
export JOBS="${JOBS:-4}"
echo "== Build environment =="
uname -a
free -h
df -h "$ROOT"
"$CLANG_BIN/clang" --version | head -n 1
echo "== Building kernel and modules =="
bash "$ROOT/scripts/build-nethunter-aosp-gki.sh" "$KERNEL_SRC" "$ROOT/out-fogona-aosp-gki"
