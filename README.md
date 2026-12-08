# Kali NetHunter for Xiaomi Mi A2 Lite (daisy)

Kali NetHunter 2026.3 kernel and full arm64 rootfs port for the Xiaomi Mi A2 Lite / Redmi 6 Pro (`daisy`), targeting LineageOS 18.1 (Android 11) on Linux 4.9.337.

Older unofficial NetHunter images for `daisy` shipped without `CONFIG_MAC80211` or external USB wireless drivers. This build enables mac80211 packet injection, external Wi-Fi/Bluetooth adapters, HID/BadUSB, RTL-SDR, and CAN bus support while preserving Magisk root.

> **Warning:** Flashing a custom kernel can leave your device unable to boot. Make sure your bootloader is unlocked, TWRP/fastboot is working, and you have backed up your stock `boot` partition before flashing.

## Build Overview

* **Kali Chroot:** Rolling 2026.3, arm64 full (~11 GB installed)
* **NetHunter Apps:** NetHunter 2026.3, Terminal 2025.4, KeX v5.2.5-1
* **Kernel:** 4.9.337 (built from source for `daisy`)
* **Root:** Compatible with Magisk 29.0 (preserves existing boot ramdisk)

### Enabled Kernel Features

* **802.11 / Injection:** `mac80211`, mesh, `cfg80211` wext, Wi-Fi packet injection patch
* **USB Wi-Fi:** RTL8812AU/8821AU (out-of-tree), RTL8188EU/8192CU (`r8188eu`, `rtl8192cu`), `rtl8xxxu`, `rtl8187`, Atheros (`ath9k_htc`, `carl9170`, `ath6kl_usb`), MediaTek `mt7601u`, Ralink `rt2800usb` (RT33xx/35xx/3573/53xx/55xx), ZyDAS `zd1211rw`, RNDIS WLAN
* **USB Ethernet:** RTL8150, RTL8152
* **Bluetooth:** USB HCI (`btusb` + Broadcom/Realtek), UART (H4/3-wire/BCSP), virtual HCI (`hci_vhci`), BCM203x/BPA10x/BFUSB
* **HID / BadUSB:** configfs HID function, `hidraw`, `uhid`, `hiddev`
* **USB Serial:** `option`, `ch341`, `pl2303`, `ftdi_sio`, `cp210x`, `ark3116`, `mct_u232` (Proxmark, GPS, serial adapters), host-side CDC ACM
* **CAN Bus:** core, raw/bcm/gw/vcan/slcan, `gs_usb`, `kvaser_usb`, `peak_usb`, `8dev_usb`
* **SDR:** DVB-USB(+v2), `rtl28xxu`, `rtl2830/2832/2832_sdr`, `airspy`, `hackrf`, `msi2500`
* **Filesystems & Networking:** squashfs(+xz), overlayfs, FUSE, loop, devtmpfs, NFS client/server, CIFS, netfilter extras, PPP, tun/veth/macvlan, TCP BBR

## Compatibility

Verify your device codename before doing anything:

```sh
adb shell getprop ro.product.device
# Expected output: daisy
```

Do **not** flash this on `jasmine_sprout` (Mi A2) or `laurel_sprout` (Mi A3); they are completely different hardware.

### ROM Compatibility

This kernel was built and tested against `LineageOS 18.1-20220517-UNOFFICIAL-daisy`, which uses stock Android 10 vendor blobs (`xiaomi/daisy/daisy_sprout:10/QKQ1.191002.002/V11.0.21.0.QDLMIXM`, VNDK 30).

| Target | Status | Notes |
|---|---|---|
| LineageOS 18.1 & other Android 10/11 ROMs on stock vendor (Pixel Experience 11, crDroid 7, ArrowOS 11) | Supported | Same `msm8953` kernel ABI and VNDK 30 vendor stack. Use the zip installer so your ROM's ramdisk is preserved. |
| Android 12–14 ROMs (4.9-based) | Unsupported as-is | Android 12+ `lmkd` and scheduler expect `CONFIG_PSI`, `CONFIG_MEMCG`, dma-buf heaps, `binderfs`, and `uclamp`, which are not enabled here. |
| Linux 4.19 / Android 16–17 ROMs | Incompatible | Different kernel base, DT, and vendor blobs. |
| `sakura` (Redmi 6 Pro India) | Untested | Same SoC and the build compiles the `sakura` DTB, so it may boot, but it has not been tested on hardware. |

If you are on an Android 12+ ROM, reuse the config fragment, patches, and scripts in `build/` against your ROM's own kernel source rather than flashing the prebuilt binary.

## Prerequisites

1. **Unlocked bootloader:**
   ```sh
   adb reboot bootloader
   fastboot getvar unlocked   # unlocked: yes
   ```
2. **LineageOS 18.1 (Android 11)** installed and booting.
3. **Magisk** installed (tested on v29.0). If flashing via TWRP, install Magisk before flashing NetHunter.
4. **TWRP recovery** (or `adb sideload` capability). Because `daisy` is A/B without a dedicated recovery partition, `fastboot boot twrp.img` is fine.
5. **~14 GB free on `/data`** for the unpacked arm64 chroot plus temporary zip space.
6. `adb` and `fastboot` on your host machine.

### Back Up Your Boot Partition

Before flashing, pull a copy of your current boot slot (usually `boot_a`):

```sh
adb reboot bootloader
fastboot getvar current-slot

# From a rooted running system:
adb shell 'su -c "dd if=/dev/block/bootdevice/by-name/boot_a of=/sdcard/boot_a-backup.img"'
adb pull /sdcard/boot_a-backup.img
```

## Downloads

Grab the build artifacts from the **Releases** page:

| File | Size | Description |
|---|---|---|
| `nethunter-2026.3-daisy-los-eleven-kalifs_full.zip` | 1.96 GiB | Full installer: kernel, NetHunter Magisk module, apps, and Kali arm64 full rootfs. |
| `nethunter-daisy-boot.img` | 64 MiB | Prepatched `boot_a` image (kernel only; keeps existing ramdisk/Magisk). |
| `Image.gz-dtb` / `dtb.img` | 15 MB / 532 KB | Raw kernel and device tree for manual repacking. |
| `daisy-nethunter-kernel.config` | 140 KB | Full kernel `.config` used for this release. |
| `SHA256SUMS` | — | SHA-256 checksums. |

Verify checksums before flashing:

```sh
sha256sum -c SHA256SUMS       # Linux
shasum -a 256 -c SHA256SUMS   # macOS
```

## Installation

### Option A: All-in-One Zip via TWRP (Recommended)

Installs the kernel, NetHunter Magisk module, Android apps, and full Kali rootfs in one pass.

1. Push the installer to the device:
   ```sh
   adb push nethunter-2026.3-daisy-los-eleven-kalifs_full.zip /sdcard/
   ```
2. Boot TWRP (**Volume Down + Power**, or `fastboot boot twrp.img`).
3. Flash the zip via **Install**, or run `adb sideload nethunter-2026.3-daisy-los-eleven-kalifs_full.zip`. Chroot extraction takes several minutes.
4. Reboot to system.

### Option B: Kernel Image via Fastboot

Use this if you only want the kernel or prefer setting up userland separately.

```sh
adb reboot bootloader
fastboot flash boot_a nethunter-daisy-boot.img
fastboot reboot
```

> Note: This port was tested on slot `_a`. Check `fastboot getvar current-slot` if you aren't sure which slot is active.

### Option C: Magisk Module (Live System)

The all-in-one zip also works directly as a Magisk module:

```sh
adb push nethunter-2026.3-daisy-los-eleven-kalifs_full.zip /data/local/tmp/nh.zip
adb shell 'su -c "magisk --install-module /data/local/tmp/nh.zip"'
adb reboot
```

If the NetHunter app fails to detect the chroot after rebooting, run the post-install helper:

```sh
adb push build/device-setup.sh /data/local/tmp/
adb shell 'su -c "sh /data/local/tmp/device-setup.sh"'
```

## First Boot & Verification

1. Keep the phone **unlocked with the screen on** and launch the **NetHunter** app (Android 11 kills background service initialization if the screen locks).
2. Grant the Magisk superuser request and let initial script/busybox setup finish.
3. Open **NetHunter Terminal** (or run `su -c bootkali` from an ADB shell) to drop into `root@kali:~#`.

The chroot installs to `/data/local/nhsystem/kali-arm64`, symlinked at `/data/local/nhsystem/kalifs`.

### Sanity Checks

```sh
# Confirm kernel version
adb shell uname -r
# 4.9.337-MagicKali_Kernel-gd9e325b101f5-dirty

# Confirm root context
adb shell 'su -c id'
# uid=0(root) ... context=u:r:magisk:s0

# Confirm mac80211 and USB wireless drivers are registered
adb shell 'ls /sys/class/ieee80211'
adb shell 'ls /sys/bus/usb/drivers/ | grep -E "ath9k_htc|mt7601u|rt2800usb|rtl8xxxu|r8188eu"'

# Test monitor mode with an external OTG Wi-Fi adapter
adb shell 'su -c bootkali'
iw dev
airmon-ng start wlan1
iw dev wlan1mon info
```

## Uninstall

To remove NetHunter while keeping root, remove the module in Magisk Manager or run:

```sh
adb shell 'su -c "rm -rf /data/adb/modules/nethunter /data/local/nhsystem"'
```

To restore your previous kernel:

```sh
adb reboot bootloader
fastboot flash boot_a boot_a-backup.img
fastboot reboot
```

Depending on the installer payload, NetHunter may also place firmware or init scripts in `/system`. For a completely clean state, dirty-flash your LineageOS `system` image and re-flash Magisk.

## Troubleshooting

| Issue | Cause / Fix |
|---|---|
| Phone boots, but ADB/MTP are dead and USB enumerates as `CDC Composite Gadget` | Legacy USB gadget drivers were compiled in (e.g., from an older test build) and claimed the `dwc3` controller at boot. Flash the current `boot.img`. |
| Root disappears after flashing | The bootloader appends `skip_initramfs` to unverified boot images, bypassing `magiskinit`. Make sure you are running the kernel from this repo, which patches that out. |
| NetHunter app reports "chroot not installed" even though files exist | Missing superuser policy or symlinks. Run `build/device-setup.sh` as root and reboot. |
| App crashes on startup (`IllegalStateException` in `CompatCheckService`) | Android 11 background execution limit. Keep the screen awake and unlocked while opening the app. |
| `bootkali: not found` | Missing Magisk module symlinks. Run `build/device-setup.sh` and reboot. |
| Binaries inside chroot fail with `cannot execute binary` | Architecture mismatch. Use an `arm64` chroot, not `armhf`. |
| `Flashing is not allowed in Lock State` | Bootloader is locked. Unlock via Xiaomi's Mi Unlock tool (wipes `/data`). |
| `verifiedbootstate` shows `orange` | Normal behavior for any unlocked bootloader running a custom kernel. |

## Building from Source

The Docker build environment expects **arm64 Linux** (native arm64 host, or Apple Silicon via Colima/OrbStack). Because Google's old Android prebuilt toolchains are x86_64-only and this vendor tree hardcodes `LD = ld.lld`, the container builds with native `aarch64-linux-gnu-gcc` and `lld`.

```sh
# 1. Build the toolchain container
docker build --platform linux/arm64 -t nh-kbuild -f build/Dockerfile build

# 2. Clone and compile inside the container (must run on a case-sensitive volume)
docker run --rm -v nhbuild:/build -v "$PWD/build":/scripts --platform linux/arm64 nh-kbuild bash -c '
  git clone --depth 1 -b daisy [https://github.com/DEDSEC-ROMS/MagicKali_Kernel.git](https://github.com/DEDSEC-ROMS/MagicKali_Kernel.git) /build/src/kernel2
  /scripts/setup-nh.sh      # Fixes vendor compile bugs, applies RTL88XXAU + UB500 patches
  /scripts/patch-skip.sh    # Ignores bootloader skip_initramfs flag
  /scripts/build-final.sh   # Merges daisy_defconfig + NH fragment, runs config assertions, compiles
'
# Output: /build/out-final/arch/arm64/boot/Image.gz-dtb and dts/qcom/*.dtb
```

Repack against an existing boot image to preserve its ramdisk:

```sh
build/repack-boot.sh boot_a-backup.img Image.gz-dtb dtb.img nethunter-daisy-boot.img
```

To build the full flashable zip, clone [`kali-nethunter-installer`](https://gitlab.com/kalilinux/nethunter/build-scripts/kali-nethunter-installer), append `build/devices.yml.snippet` to `devices.yml`, and run:

```sh
./build.py -k daisy-los -11 --rootfs full -r 2026.3
```

## Maintainer Notes & Tree Quirks

Everything below is already handled by the scripts in `build/`, documented here for anyone rebasing or modifying the tree:

1. **Case-sensitive filesystem required:** Do not clone the kernel tree onto a default macOS APFS volume. Netfilter files like `xt_HL.c` / `xt_hl.c` and `xt_TCPMSS.c` / `xt_tcpmss.c` will collide, failing the build with missing target errors.
2. **Latent vendor source bugs:** Enabling extra NetHunter configs exposes several broken files in the CAF/vendor tree:
   * `include/linux/math64.h` is missing `DIV64_U64_ROUND_UP`, and `mm/vmscan.c` omits `#include <linux/math64.h>`.
   * `include/net/netfilter/nf_log.h` is missing a trailing semicolon on `nf_log_trace()` (trips when `CONFIG_DEBUG_KERNEL` is set).
   * `include/media/rc-map.h` references an undefined `RC_BIT_RC5X_20` macro (breaks RTL-SDR builds).
3. **`/proc/config.gz` reports the wrong config:** `kernel/Makefile` hardcodes `config_data.gz` to `arch/arm64/configs/sakura-perf_defconfig`, so `/proc/config.gz` always dumps the stock defconfig regardless of what you actually built. Check `nm vmlinux` or `include/generated/autoconf.h` instead.
4. **Keep legacy USB gadget drivers disabled:** Enabling `CONFIG_USB_CDC_COMPOSITE`, `g_serial`, `g_ether`, `g_multi`, `g_acm_ms`, `gadgetfs`, or `functionfs` binds the `dwc3` UDC at kernel init and breaks Android's configfs USB stack (killing ADB and MTP). `build/nh.config.fragment` explicitly turns these off.
5. **`skip_initramfs` kills Magisk:** On unverified boot images, the bootloader passes `skip_initramfs` on the kernel command line, causing the kernel to bypass the boot ramdisk where `magiskinit` lives. `build/patch-skip.sh` strips this behavior.
6. **Do not seed `.config` from a live device:** Pulling `/proc/config.gz` gives you references to WALT scheduler symbols (`low_latency`, `cumulative_runnable_avg_scaled`) that don't exist at this commit. Always start from `daisy_defconfig` + `build/nh.config.fragment`.
7. **Chroot layout:** NetHunter 2026.x expects `/data/local/nhsystem/<tarball-root>` with `/data/local/nhsystem/kalifs` symlinked to it.
8. **DTB sanity check:** Before flashing a new tree's DTB, compare board/PMIC IDs against your live device:
   ```sh
   adb exec-out 'su -c "cat /sys/firmware/fdt"' > live.dtb
   dtc -I dtb -O dts live.dtb | grep -E 'model =|qcom,msm-id|qcom,board-id|qcom,pmic-id'
   ```

## Credits & License

* [Kali NetHunter](https://www.kali.org/docs/nethunter/) / OffSec for `kali-nethunter-installer` and kernel patchsets
* [DEDSEC-ROMS/MagicKali_Kernel](https://github.com/DEDSEC-ROMS/MagicKali_Kernel) (`daisy` branch) for the 4.9.337 base tree
* [LineageOS](https://lineageos.org/) `daisy` maintainers
* aircrack-ng / morrownr (RTL8812AU driver patches) and osm0sis (AnyKernel3)

The kernel, patches, config fragments, and build scripts in this repository are licensed under **GPL-2.0-only** (see [LICENSE](LICENSE)). The release binaries are built directly from the linked `MagicKali_Kernel` `daisy` branch using `build/setup-nh.sh`, `build/patch-skip.sh`, and `daisy-nethunter-kernel.config`. Bundled Kali NetHunter userland packages retain their respective upstream licenses.
