#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
# Runs the module's clock-switching code on a PC against simulated registers.
# Needs gcc and python3. Nothing touches real hardware.
set -eu
here=$(cd "$(dirname "$0")" && pwd -P)
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT INT TERM
mkdir -p "$work/inc/linux" "$work/inc/asm"
cp "$here/stub.h" "$work/inc/"; cp "$here/t.c" "$work/"
python3 - "$here/../source" "$work" <<'PY'
import re, sys
src, out = sys.argv[1:]
c = open(src + '/mt7981_oc_hold.c').read()
h = open(src + '/mt7981_oc_freq.h').read()
# every kernel header becomes the stub
for f in set(re.findall(r'#include <((?:linux|asm)/[\w/]+\.h)>', c + h)):
    open(f'{out}/inc/{f}', 'w').write('#include "stub.h"\n')
def swap(pattern, new):   # replaces ARM instructions with plain C
    global c
    c, n = re.subn(pattern, new, c, flags=re.S)
    assert n == 1, pattern
swap(r'asm volatile\("isb; mrs %0, cntvct_el0"[^;]*;', 'static u64 c; v=c+=20;')
swap(r'asm volatile\("isb\\n\\tmrs %0, cntvct_el0.*?"cc", "memory"\);', 'start=0;end=100;n=0;(void)n;')
swap(r'asm volatile\("mrs %0, cntfrq_el0"[^;]*;', 's->hz=simhz;')
swap(r'asm volatile\("mrs %0, mpidr_el1"[^;]*;', 's->core=0;')
h = re.sub(r'typedef uint(32|64)_t u\1;\n', '', h)
open(out + '/mod.c', 'w').write(c)
open(out + '/mt7981_oc_freq.h', 'w').write(h)
PY
gcc -w -I"$work/inc" -I"$work" -o "$work/t" "$work/t.c"
"$work/t"
