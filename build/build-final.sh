#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only
# Build the NetHunter kernel for daisy (Xiaomi Mi A2 Lite).
#
# Runs inside the arm64 build container (see build/Dockerfile).
# Expects: /build/src/kernel2 (kernel source, cloned in-container)
#          /scripts/nh.config.fragment
#
# Output: /build/out-final/arch/arm64/boot/Image.gz-dtb  (+ dts/qcom/*.dtb)
set -e

export ARCH=arm64 SUBARCH=arm64
export CROSS_COMPILE=aarch64-linux-gnu-
export CROSS_COMPILE_ARM32=arm-linux-gnueabi-
export PATH=/usr/bin:$PATH

O=/build/out-final
cd /build/src/kernel2

echo "### disk"
df -h /build | tail -1

echo "### configuring (daisy_defconfig + NetHunter fragment)"
rm -rf "$O"
mkdir -p "$O"
make O=$O ARCH=arm64 daisy_defconfig >/dev/null
scripts/kconfig/merge_config.sh -O $O $O/.config /scripts/nh.config.fragment > /build/merge-final.log 2>&1 || true
make O=$O ARCH=arm64 olddefconfig >> /build/merge-final.log 2>&1

## Force kconfig regeneration. The vendor tree hardcodes kernel/config_data.gz to
## arch/arm64/configs/sakura-perf_defconfig, so /proc/config.gz on the device is
## ALWAYS the stock config — never use it to verify a build. include/generated/
## autoconf.h and the vmlinux symbol table are the truth.
rm -f $O/include/config/auto.conf $O/include/generated/autoconf.h
make O=$O ARCH=arm64 olddefconfig >> /build/merge-final.log 2>&1

echo "### ASSERT: config is what we asked for"
fail=0
for s in MAC80211 MAC80211_MESH CFG80211_WEXT SQUASHFS OVERLAY_FS CAN CAN_VCAN \
         BT_HCIVHCI RTL8XXXU ATH9K_HTC R8188EU MT7601U RT2800USB USB_SERIAL_OPTION \
         DVB_RTL2832_SDR USB_AIRSPY; do
  grep -q "^CONFIG_$s=y" $O/.config || { echo "  MISSING $s"; fail=1; }
done
for s in USB_CDC_COMPOSITE USB_G_SERIAL USB_G_MULTI USB_ETH USB_GADGETFS USB_FUNCTIONFS \
         USB_G_MASS_STORAGE USB_G_ACM_MS; do
  grep -q "^CONFIG_$s=y" $O/.config && { echo "  LEGACY USB GADGET ENABLED: $s (will steal the USB controller)"; fail=1; }
done
grep -q '^CONFIG_USB_CONFIGFS_F_HID=y' $O/.config || { echo "  MISSING USB_CONFIGFS_F_HID (BadUSB)"; fail=1; }
[ $fail -eq 0 ] || { echo "!!! CONFIG CHECK FAILED"; exit 1; }
echo "  ok"

echo "### building"
make O=$O ARCH=arm64 -j"$(nproc)" Image.gz-dtb

echo "### ASSERT: resulting kernel really contains the NetHunter bits"
fail=0
grep -q '^#define CONFIG_MAC80211 1' $O/include/generated/autoconf.h || { echo "  autoconf.h: no MAC80211"; fail=1; }
for sym in ieee80211_register_hw rtl8xxxu_probe ath9k_hif_usb_probe mt7601u_probe; do
  nm $O/vmlinux 2>/dev/null | grep -q " $sym\$" || { echo "  vmlinux: missing $sym"; fail=1; }
done
[ $fail -eq 0 ] || { echo "!!! BUILD VERIFICATION FAILED"; exit 1; }
echo "  ok"

ls -la $O/arch/arm64/boot/Image.gz-dtb
echo "### DONE"
echo "### NOTE: /proc/config.gz on this device reports sakura-perf_defconfig, not this build."
