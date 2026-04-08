#!/usr/bin/env python3
"""Patch compile_appspawnx.sh to fix linking:
1. Add -lnativehelper to link command
2. Add libclang_rt.builtins.a for atomics
3. Remove --unresolved-symbols=ignore-all (force proper linking)
"""

SCRIPT = "/home/HanBingChen/adapter/build/compile_appspawnx.sh"
with open(SCRIPT, "r") as f:
    content = f.read()

changes = 0

# Fix 1: Add BUILTINS path and native-arm32 lib path
old_libs = '''LIBS="-L$ML -L$SYS_LIB -L$SYS_LIB_SDK -L$ADAPTER/out/native-arm32 -L$ADAPTER/out/adapter \\
-lc -ldl -lpthread \\
-lhilog -lipc_core.z -lsamgr_proxy.z -lbegetutil.z -lselinux.z \\
-Wl,--unresolved-symbols=ignore-all"'''

new_libs = '''BUILTINS=$OH/prebuilts/clang/ohos/linux-x86_64/llvm/lib/clang/15.0.4/lib/arm-linux-ohos/libclang_rt.builtins.a
LIBS="-L$ML -L$SYS_LIB -L$SYS_LIB_SDK -L$ADAPTER/out/native-arm32 -L$ADAPTER/out/aosp_lib -L$ADAPTER/out/adapter \\
-lc -ldl -lpthread \\
-lhilog -lipc_core.z -lsamgr_proxy.z -lbegetutil.z -lselinux.z \\
-lnativehelper -llog -lbionic_compat \\
$BUILTINS \\
-Wl,--allow-shlib-undefined"'''

if old_libs in content:
    content = content.replace(old_libs, new_libs)
    changes += 1
    print("  [1] Fixed LIBS: added -lnativehelper -llog -lbionic_compat, builtins, removed ignore-all")
else:
    print("  [1] WARN: LIBS block not found (may differ)")

with open(SCRIPT, "w") as f:
    f.write(content)

print(f"\nDone: {changes} changes applied to {SCRIPT}")
