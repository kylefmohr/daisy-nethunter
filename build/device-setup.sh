#!/system/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
# NetHunter-on-daisy helper: repair / verify the user-space side of the port.
#
# Run on the phone, as root:
#   adb push build/device-setup.sh /data/local/tmp/
#   adb shell 'su -c "sh /data/local/tmp/device-setup.sh"'
#
# The TWRP installer does all of this automatically. Use this script if you
# installed only the boot image + Magisk module and the app says the chroot is
# not installed, or if bootkali is missing from a shell.
set -e

BASE=/data/local/nhsystem
MOD=/data/adb/modules/nethunter
APP=com.offsec.nethunter

log() { echo "[*] $*"; }

# ---------------------------------------------------------------- chroot ----
# The 2026.x app expects the real rootfs in $BASE/<arch> and $BASE/kalifs to be
# a *symlink* to it (it derives <arch> from the rootfs tarball's top directory).
ARCH=""
for d in kali-arm64 kali-armhf arm64 armhf; do
  if [ -d "$BASE/$d" ] && [ ! -L "$BASE/$d" ]; then ARCH=$d; break; fi
done
if [ -z "$ARCH" ]; then
  # maybe someone extracted it as kalifs only: convert to the expected layout
  if [ -d "$BASE/kalifs" ] && [ ! -L "$BASE/kalifs" ]; then
    ARCH=kali-arm64
    log "converting $BASE/kalifs -> $BASE/$ARCH"
    for m in $(mount | grep "$BASE/" | awk '{print $3}' | sort -r); do
      umount -l "$m" 2>/dev/null || true
    done
    mv "$BASE/kalifs" "$BASE/$ARCH"
  else
    echo "[!] No Kali rootfs found in $BASE — install the NetHunter zip first." >&2
    exit 1
  fi
fi

[ -L "$BASE/kalifs" ] && rm -f "$BASE/kalifs"
ln -sfn "$BASE/$ARCH" "$BASE/kalifs"
log "chroot: $BASE/$ARCH (kalifs -> $ARCH)"

[ -x "$BASE/kalifs/bin/bash" ] || echo "[!] $BASE/kalifs/bin/bash missing — rootfs looks incomplete" >&2

# ------------------------------------------------------------ bootkali -----
# The app ships these in its APK assets; it extracts them on first launch.
SCRIPTS=""
for d in /data/data/$APP/files/scripts /data/data/$APP/scripts /data/data/$APP/assets/scripts; do
  [ -x "$d/bootkali" ] && SCRIPTS=$d && break
done

if [ -n "$SCRIPTS" ]; then
  mkdir -p "$MOD/system/bin"
  for s in bootkali bootkali_init bootkali_login bootkali_bash killkali; do
    [ -e "$SCRIPTS/$s" ] && ln -sf "$SCRIPTS/$s" "$MOD/system/bin/$s"
  done
  log "bootkali symlinks -> $SCRIPTS (active after reboot)"
else
  echo "[!] App scripts not extracted yet. Open the NetHunter app once, then re-run this script." >&2
fi

# ------------------------------------------------------- magisk su policy --
# The app's "is the chroot installed?" check shells out through su. If Magisk
# has not granted it, the check fails and the app shows the chroot as missing.
UID_APP=$(stat -c %u /data/data/$APP 2>/dev/null || echo "")
if [ -n "$UID_APP" ]; then
  CUR=$(magisk --sqlite "SELECT policy FROM policies WHERE uid=$UID_APP" 2>/dev/null | tr -dc '0-9')
  if [ "$CUR" != "2" ]; then
    magisk --sqlite "INSERT OR REPLACE INTO policies (uid,policy,until,logging,notification) VALUES ($UID_APP,2,0,1,1)" 2>/dev/null || \
    magisk --sqlite "UPDATE policies SET policy=2 WHERE uid=$UID_APP" 2>/dev/null || true
    log "granted Magisk su to $APP (uid $UID_APP) — reboot to apply"
  else
    log "Magisk su already granted to $APP (uid $UID_APP)"
  fi
fi

# ------------------------------------------------------------ permissions --
for p in ACCESS_BACKGROUND_LOCATION ACCESS_COARSE_LOCATION ACCESS_FINE_LOCATION \
         READ_EXTERNAL_STORAGE WRITE_EXTERNAL_STORAGE WRITE_SECURE_SETTINGS; do
  pm grant $APP android.permission.$p 2>/dev/null && log "granted $p"
done

# ------------------------------------------------------------- smoke test --
log "testing chroot (Kali must be installed)"
/data/adb/magisk/busybox chroot "$BASE/kalifs" /usr/bin/env -i \
  PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
  /bin/bash -c 'head -1 /etc/os-release'

log "done."
