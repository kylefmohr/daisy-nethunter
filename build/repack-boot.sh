#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only
# Repack a boot image for daisy with a freshly built kernel.
#
# Usage: repack-boot.sh <stock-boot.img> <Image|Image.gz-dtb> <dtb.img> <out-boot.img>
#        (run inside the arm64 Linux build container, or any Linux box with
#         magiskboot available — it is an AArch64 Android binary)
#
# The stock boot image supplies the ramdisk (which contains Magisk) and the
# boot header/cmdline. Only the kernel and appended DTB are replaced.
set -e

STOCK=${1:?stock boot image}
KIMG=${2:?kernel image (Image or Image.gz-dtb)}
DTB=${3:?dtb.img}
OUT=${4:?output boot image}

# magiskboot: use $MAGISKBOOT, a local copy, or pull it from a rooted phone.
MB=${MAGISKBOOT:-}
for cand in "$MB" /build/tools/magiskboot ./magiskboot; do
  [ -n "$cand" ] && [ -x "$cand" ] && MB=$cand && break
done
if [ -z "$MB" ] || [ ! -x "$MB" ]; then
  if command -v adb >/dev/null && adb get-state >/dev/null 2>&1; then
    echo "[i] pulling magiskboot from device"
    adb exec-out 'su -c "cat /data/adb/magisk/magiskboot"' > ./magiskboot && chmod +x ./magiskboot
    MB=./magiskboot
  else
    echo "[!] magiskboot not found. Set MAGISKBOOT=/path/to/magiskboot"
    echo "    (it ships with Magisk: /data/adb/magisk/magiskboot on the phone)"
    exit 1
  fi
fi

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
cd "$WORK"

cp "$STOCK" stock.img
"$MB" unpack stock.img >/dev/null

# If the kernel is already Image.gz-dtb (kernel + appended dtb) use it as the
# kernel and keep the DTB separate, which is what magiskboot expects.
case "$KIMG" in
  *.gz-dtb) cp "$KIMG" kernel ;;
  *)        cp "$KIMG" kernel ;;
esac
cp "$DTB" kernel_dtb

"$MB" repack stock.img "$OUT"

# sanity: kernel/DTB must round-trip
"$MB" unpack "$OUT" >/dev/null
cmp -s kernel_dtb "$DTB" && echo "[+] DTB verified" || { echo "[!] DTB mismatch"; exit 1; }
echo "[+] Wrote $OUT"
