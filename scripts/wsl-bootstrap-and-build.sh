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
echo "== Assembling WLAN driver (qcacld + cmn + fw-api + platform) =="
STAGING_DIR="$KERNEL_SRC/drivers/staging"
[[ -d "$STAGING_DIR/qcacld-3.0" ]] || git clone --depth 1 --branch android-14-release-u1tf34.100-35-5-3-1 https://github.com/MotorolaMobilityLLC/vendor-qcom-opensource-wlan-qcacld-3.0.git "$STAGING_DIR/qcacld-3.0"
[[ "$(git -C "$STAGING_DIR/qcacld-3.0" rev-parse HEAD)" == "ec0b37417c4c10ca6ce4ab7da5b499623b821275" ]] || fail "qcacld commit mismatch"
[[ -d "$STAGING_DIR/qca-wifi-host-cmn" ]] || git clone --depth 1 --branch android-14-release-u1tr34.8-19-11 https://github.com/MotorolaMobilityLLC/vendor-qcom-opensource-wlan-qca-wifi-host-cmn.git "$STAGING_DIR/qca-wifi-host-cmn"
[[ -d "$STAGING_DIR/fw-api" ]] || git clone --depth 1 --branch android-14-release-u1tr34.8-19-11 https://github.com/MotorolaMobilityLLC/vendor-qcom-opensource-wlan-fw-api.git "$STAGING_DIR/fw-api"
[[ -d "$STAGING_DIR/platform" ]] || git clone --depth 1 --branch android-14-release-u1tf34.100-35-5-3-1 https://github.com/MotorolaMobilityLLC/vendor-qcom-opensource-wlan-platform.git "$STAGING_DIR/platform"
printf '%s\n' 'include $(src)/Kbuild' > "$STAGING_DIR/qcacld-3.0/Makefile"
grep -q 'qcacld-3.0/Kconfig' "$STAGING_DIR/Kconfig" || printf '\nsource "drivers/staging/qcacld-3.0/Kconfig"\n' >> "$STAGING_DIR/Kconfig"
grep -q 'qcacld-3.0/$' "$STAGING_DIR/Makefile" || printf 'obj-$(CONFIG_QCA_CLD_WLAN) += qcacld-3.0/\n' >> "$STAGING_DIR/Makefile"
if [[ ! -x "$TOOLCHAIN_DIR/clang" ]]; then
  echo "== Fetching AOSP Clang r450784 (14.0.7; 'd' iteration - 'e' dir unpublished upstream) =="
  TARBALL="$(dirname "$TOOLCHAIN_DIR")/clang-r450784d-android-13.0.0_r84.tar.gz"
  curl -fL --retry 3 -o "$TARBALL" "https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/refs/tags/android-13.0.0_r84/clang-r450784d.tar.gz"
  mkdir -p "$(dirname "$TOOLCHAIN_DIR")/clang-r450784d"
  tar -xzf "$TARBALL" -C "$(dirname "$TOOLCHAIN_DIR")/clang-r450784d"
  ln -sfn "$(dirname "$TOOLCHAIN_DIR")/clang-r450784d" "$(dirname "$TOOLCHAIN_DIR")/clang-r450784e"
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
