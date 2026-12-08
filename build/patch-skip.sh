#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only
set -e
cd /build/src/kernel2
python3 - <<'PY'
p="init/initramfs.c"
s=open(p).read()
old = """static int __init skip_initramfs_param(char *str)
{
	if (*str)
		return 0;
	do_skip_initramfs = 1;
	return 1;
}"""
new = """static int __init skip_initramfs_param(char *str)
{
	/*
	 * NetHunter/daisy: the bootloader appends "skip_initramfs" whenever the
	 * boot image is not AVB-verified (orange state), which happens with any
	 * custom kernel. Skipping the initramfs would also skip Magisk's
	 * magiskinit in the boot ramdisk, killing root. Ignore the parameter so
	 * the ramdisk is always used, which is how this device booted before.
	 */
	pr_info("skip_initramfs: ignored (custom kernel)\n");
	return 1;
}"""
if new in s:
    print("already patched")
elif old in s:
    s=s.replace(old,new,1); open(p,"w").write(s); print("patched init/initramfs.c")
else:
    raise SystemExit("pattern not found")
PY
