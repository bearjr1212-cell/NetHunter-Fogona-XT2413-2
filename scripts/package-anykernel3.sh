#!/usr/bin/env bash
set -euo pipefail
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
DIST="$ROOT/dist"
RELEASE="5.15.167-android13-8-00004-gc45ba1d7a722-ab13116688"
AK3_REF="41f04bdb4ee30a44e429c2c1131d5e8bb32b15f1"
KERNEL="$DIST/Image.gz"
OUT="$DIST/fogona-nethunter-${RELEASE}-anykernel3.zip"
[[ -s "$KERNEL" ]] || { echo "FAIL: $KERNEL missing" >&2; exit 1; }
command -v git >/dev/null
command -v zip >/dev/null
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
AK3="$WORK/AnyKernel3"
git clone --quiet https://github.com/osm0sis/AnyKernel3.git "$AK3"
git -C "$AK3" checkout --quiet --detach "$AK3_REF"
cat > "$AK3/anykernel.sh" <<'AK3'
properties() { '
kernel.string=NetHunter Fogona XT2413-2
do.devicecheck=1
do.modules=0
do.systemless=0
do.cleanup=1
do.cleanuponabort=0
device.name1=fogona
supported.versions=14
'; }
BLOCK=/dev/block/bootdevice/by-name/boot;
IS_SLOT_DEVICE=1;
RAMDISK_COMPRESSION=auto;
PATCH_VBMETA_FLAG=auto;
. tools/ak3-core.sh;
ui_print "NetHunter Fogona XT2413-2";
ui_print "Preserving stock ramdisk and vendor_boot/DTB";
split_boot;
flash_boot;
AK3
cp "$KERNEL" "$AK3/Image.gz"
cp "$DIST/fogona-nethunter.config" "$AK3/" 2>/dev/null || true
(
  cd "$AK3"
  zip -qr9 "$OUT" . -x '.git/*' 'README.md' '*placeholder*'
)
unzip -t "$OUT" >/dev/null
sha256sum "$OUT" >> "$DIST/SHA256SUMS"
echo "AnyKernel3 package created: $OUT"
ls -lh "$OUT"

