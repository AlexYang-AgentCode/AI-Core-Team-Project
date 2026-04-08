#!/usr/bin/env python3
"""Patch cross_compile_arm32.sh to fix linking issues:
1. Add libclang_rt.builtins.a for __sync_val_compare_and_swap_1
2. Add -llog to libnativehelper
3. Add -lbegetutil.z to libbionic_compat
4. Sync built libs to aosp_lib/
"""

import sys

SCRIPT = "/home/HanBingChen/adapter/build/cross_compile_arm32.sh"
with open(SCRIPT, "r") as f:
    content = f.read()

changes = 0

# Fix 1: Add BUILTINS and OH syslib paths after LNK definition
old_lnk = 'LNK="$CXX --target=arm-linux-ohos -B$ML -L$ML -L$O -shared -fPIC"'
new_lnk = '''LNK="$CXX --target=arm-linux-ohos -B$ML -L$ML -L$O -shared -fPIC"
BUILTINS=$OH/prebuilts/clang/ohos/linux-x86_64/llvm/lib/clang/15.0.4/lib/arm-linux-ohos/libclang_rt.builtins.a
# OH system lib paths for cross-lib linking
OH_SYSLIB=$OH_OUT/packages/phone/system/lib
OH_PLATFORMSDK=$OH_SYSLIB/platformsdk'''

if old_lnk in content:
    content = content.replace(old_lnk, new_lnk)
    changes += 1
    print("  [1] Added BUILTINS and OH_PLATFORMSDK vars")
else:
    print("  [1] WARN: LNK line not found, may already be patched")

# Fix 2: Add $BUILTINS to strict link command
old_strict = '-lc $EXTRA_LIBS -ldl -lpthread 2>/tmp/cc100/${N}_link.err'
new_strict = '-lc $EXTRA_LIBS -ldl -lpthread $BUILTINS 2>/tmp/cc100/${N}_link.err'
if old_strict in content:
    content = content.replace(old_strict, new_strict)
    changes += 1
    print("  [2] Added $BUILTINS to strict link")
else:
    print("  [2] WARN: strict link line not found")

# Fix 2b: Add $BUILTINS to relaxed link command
old_relaxed = '-lc $EXTRA_LIBS -ldl -lpthread \\\n            -Wl,--unresolved-symbols=ignore-all 2>/tmp/cc100/${N}_link2.err'
new_relaxed = '-lc $EXTRA_LIBS -ldl -lpthread $BUILTINS \\\n            -Wl,--unresolved-symbols=ignore-all 2>/tmp/cc100/${N}_link2.err'
if old_relaxed in content:
    content = content.replace(old_relaxed, new_relaxed)
    changes += 1
    print("  [2b] Added $BUILTINS to relaxed link")
else:
    print("  [2b] WARN: relaxed link line not found")

# Fix 3: Add -lbegetutil.z for bionic_compat
old_bc = '[ "$N" = "bionic_compat" ] && EXTRA_LIBS=""'
new_bc = '[ "$N" = "bionic_compat" ] && EXTRA_LIBS="-L$OH_PLATFORMSDK -lbegetutil.z"'
if old_bc in content:
    content = content.replace(old_bc, new_bc)
    changes += 1
    print("  [3] Added -lbegetutil.z for bionic_compat")
else:
    print("  [3] WARN: bionic_compat EXTRA_LIBS line not found")

# Fix 4: Add -llog for nativehelper
old_stubs = '[ "$N" = "art_runtime_stubs" ] && EXTRA_LIBS=""'
new_stubs = '[ "$N" = "art_runtime_stubs" ] && EXTRA_LIBS=""\n    [ "$N" = "nativehelper" ] && EXTRA_LIBS="-lbionic_compat -llog"'
if old_stubs in content:
    content = content.replace(old_stubs, new_stubs)
    changes += 1
    print("  [4] Added -llog for nativehelper")
else:
    print("  [4] WARN: art_runtime_stubs EXTRA_LIBS line not found")

# Fix 5: Add aosp_lib sync before FINAL REPORT
sync_marker = '# ============================================================\n# FINAL REPORT\n# ============================================================'
sync_block = '''# ============================================================
# Sync to aosp_lib for deployment
# ============================================================
echo ""
echo "--- Syncing to aosp_lib/ ---"
AOSP_LIB="$ADAPTER_ROOT/out/aosp_lib"
mkdir -p "$AOSP_LIB"
for lib in $O/lib*.so; do
    cp -v "$lib" "$AOSP_LIB/"
done
echo "  Synced $(ls $AOSP_LIB/lib*.so 2>/dev/null | wc -l) libraries to aosp_lib/"

''' + sync_marker

if sync_marker in content and 'Sync to aosp_lib' not in content:
    content = content.replace(sync_marker, sync_block)
    changes += 1
    print("  [5] Added aosp_lib sync step")
elif 'Sync to aosp_lib' in content:
    print("  [5] SKIP: aosp_lib sync already present")
else:
    print("  [5] WARN: FINAL REPORT marker not found")

with open(SCRIPT, "w") as f:
    f.write(content)

print(f"\nDone: {changes} changes applied to {SCRIPT}")
