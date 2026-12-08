#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only
# Prepare MagicKali (daisy, 4.9.337) kernel source with NetHunter patches
set -e
SRC=/build/src/kernel2
cd "$SRC"

echo "== 1. math64: add DIV64_U64_ROUND_UP (missing backport) =="
python3 - <<'PY'
p="include/linux/math64.h"
s=open(p).read()
if "DIV64_U64_ROUND_UP" not in s:
    block = ("/*\n"
             " * DIV64_U64_ROUND_UP - unsigned 64bit divide with 64bit divisor, rounded up\n"
             " */\n"
             "#define DIV64_U64_ROUND_UP(ll, d)\t\\\n"
             "\t({ u64 _tmp = (d); div64_u64((ll) + _tmp - 1, _tmp); })\n\n")
    anchor = "#endif /* BITS_PER_LONG */\n"
    s = s.replace(anchor, anchor + "\n" + block, 1)
    open(p,"w").write(s)
    print("  patched include/linux/math64.h")
else:
    print("  already present")
PY

echo "== 2. vmscan: include math64.h =="
python3 - <<'PY'
p="mm/vmscan.c"
s=open(p).read()
if "linux/math64.h" not in s:
    s=s.replace("#include <linux/mm.h>","#include <linux/mm.h>\n#include <linux/math64.h>",1)
    open(p,"w").write(s); print("  patched mm/vmscan.c")
else: print("  already present")
PY

echo "== 3. NetHunter patches =="
# Fetch the upstream patch set (the 4.09 dir contains symlinks into 4.04/4.14,
# hence cp -aL).
KH=/build/kbuilder
[ -d "$KH" ] || git clone --depth 1 https://gitlab.com/kalilinux/nethunter/build-scripts/kali-nethunter-kernel-builder.git "$KH"
mkdir -p /build/patches
cp -aL "$KH"/patches/4.09/. /build/patches/
for p in add-rtl88xxau-5.6.4.2-drivers.patch add-ub500-to-btusb.patch; do
  if patch -p1 --dry-run --forward --silent < "/build/patches/$p" >/dev/null 2>&1; then
    patch -p1 --forward < "/build/patches/$p" | tail -2
    echo "  applied $p"
  else
    echo "  SKIP (already applied or failed): $p"
  fi
done

echo "== 4. nf_log.h: missing semicolon in nf_log_trace decl (CONFIG_DEBUG_KERNEL path) =="
python3 - <<'PY'
p="include/net/netfilter/nf_log.h"
s=open(p).read()
bad="""		   const struct nf_loginfo *li,
		   const char *fmt, ...)

#else
static inline void nf_log_packet"""
good="""		   const struct nf_loginfo *li,
		   const char *fmt, ...);

#else
static inline void nf_log_packet"""
if bad in s:
    s=s.replace(bad,good,1); open(p,"w").write(s); print("  patched")
else:
    print("  already ok")
PY

echo "== 5. rc-map.h: RC_BIT_RC5X_20 does not exist in 4.9 (breaks RTL-SDR build) =="
python3 - <<'PY'
p="include/media/rc-map.h"
s=open(p).read()
if "RC_BIT_RC5X_20" in s:
    s=s.replace("RC_BIT_RC5X_20","RC_BIT_RC5X")
    open(p,"w").write(s); print("  patched")
else:
    print("  already ok")
PY
