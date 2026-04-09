#!/bin/bash
# Standalone compilation of appspawn-x for ARM32
# Uses OH clang + OH system libraries directly (bypasses GN/ninja)
set -o pipefail

OH="${OH_ROOT:-/home/HanBingChen/oh}"
ADAPTER="${ADAPTER_ROOT:-/home/HanBingChen/adapter}"
O="$ADAPTER/out/adapter"

CXX=$OH/prebuilts/clang/ohos/linux-x86_64/llvm/bin/clang++
CC=$OH/prebuilts/clang/ohos/linux-x86_64/llvm/bin/clang

if [ -d "$OH/out/rk3568" ]; then OH_OUT="$OH/out/rk3568"
else echo "ERROR: OH output dir not found"; exit 1; fi

SR=$OH_OUT/obj/third_party/musl/usr
ML=$SR/lib/arm-linux-ohos
SYS_LIB=$OH_OUT/packages/phone/system/lib
SYS_LIB_SDK=$SYS_LIB/platformsdk

mkdir -p $O

echo "=========================================="
echo "  appspawn-x compilation (ARM32)"
echo "=========================================="

# Include paths
INC="-I$ADAPTER/framework/appspawn-x/src \
-I$OH/base/startup/appspawn/interfaces/innerkits/include \
-I$OH/base/startup/appspawn/standard/appspawn_msg/include \
-I$OH/base/startup/init/interfaces/innerkits/include \
-I$OH/base/startup/init/interfaces/innerkits/include/syspara \
-I$OH/base/hiviewdfx/hilog/interfaces/native/innerkits/include \
-I$OH/commonlibrary/c_utils/base/include \
-I$OH/foundation/communication/ipc/interfaces/innerkits/ipc_core/include \
-I$OH/foundation/systemabilitymgr/samgr/interfaces/innerkits/samgr_proxy/include \
-I$OH/third_party/json/include \
-I$ADAPTER/framework/appspawn-x/bionic_compat/include \
-I${AOSP_ROOT:-/home/HanBingChen/aosp}/libnativehelper/include_jni \
-I${AOSP_ROOT:-/home/HanBingChen/aosp}/libnativehelper/include \
-I${AOSP_ROOT:-/home/HanBingChen/aosp}/libnativehelper/include_platform_header_only \
-I${AOSP_ROOT:-/home/HanBingChen/aosp}/libnativehelper/include_platform"

BC=$ADAPTER/framework/appspawn-x/bionic_compat/include
CFLAGS="--target=arm-linux-ohos --sysroot=$SR -I$SR/include/arm-linux-ohos \
-fPIC -O2 -std=c++17 -D__OHOS__ \
-include $BC/libcxx_compat.h -I$BC \
-Wno-unused-parameter -Wno-missing-field-initializers -Wno-error"

SRCS="$ADAPTER/framework/appspawn-x/src/main.cpp \
$ADAPTER/framework/appspawn-x/src/appspawnx_runtime.cpp \
$ADAPTER/framework/appspawn-x/src/spawn_server.cpp \
$ADAPTER/framework/appspawn-x/src/child_main.cpp"

# Compile
TMP=/tmp/appspawnx_build
rm -rf $TMP && mkdir -p $TMP
ok=0; fl=0
for src in $SRCS; do
    name=$(basename $src .cpp)
    echo -n "  Compiling $name... "
    if $CXX $CFLAGS $INC -c -o $TMP/$name.o $src 2>$TMP/$name.err; then
        echo "OK"
        ok=$((ok+1))
    else
        echo "FAIL"
        head -5 $TMP/$name.err | sed 's/^/    /'
        fl=$((fl+1))
    fi
done

echo ""
echo "  Compiled: $ok/$(( ok + fl ))"

if [ $ok -eq 0 ]; then
    echo "  ❌ No objects, skipping link"
    exit 1
fi

# Link
echo -n "  Linking appspawn-x... "
OBJ=$(ls $TMP/*.o 2>/dev/null | tr '\n' ' ')
BUILTINS=$OH/prebuilts/clang/ohos/linux-x86_64/llvm/lib/clang/15.0.4/lib/arm-linux-ohos/libclang_rt.builtins.a
LIBS="-L$ML -L$SYS_LIB -L$SYS_LIB_SDK -L$ADAPTER/out/native-arm32 -L$ADAPTER/out/aosp_lib -L$ADAPTER/out/adapter \
-lc -ldl -lpthread \
-lhilog -lipc_core.z -lsamgr_proxy.z -lbegetutil.z -lselinux.z \
-lnativehelper -llog -lbionic_compat -lart_runtime_stubs \
$BUILTINS \
-Wl,--allow-shlib-undefined"

if $CXX --target=arm-linux-ohos -B$ML $OBJ $LIBS -o $O/appspawn-x 2>$TMP/link.err; then
    echo "OK"
    sz=$(ls -lh $O/appspawn-x | awk '{print $5}')
    echo "  ✅ appspawn-x: $sz"
else
    echo "FAIL (trying relaxed)"
    head -5 $TMP/link.err | sed 's/^/    /'
fi

echo ""
ls -lh $O/appspawn-x 2>/dev/null
