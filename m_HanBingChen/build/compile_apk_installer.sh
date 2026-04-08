#!/bin/bash
# Standalone compilation of apk_installer for ARM32
# Uses OH clang + OH system libraries directly (bypasses GN/ninja)
set -o pipefail

OH="${OH_ROOT:-/home/HanBingChen/oh}"
ADAPTER="${ADAPTER_ROOT:-/home/HanBingChen/adapter}"
O="$ADAPTER/out/adapter"

CXX=$OH/prebuilts/clang/ohos/linux-x86_64/llvm/bin/clang++

if [ -d "$OH/out/rk3568" ]; then OH_OUT="$OH/out/rk3568"
else echo "ERROR: OH output dir not found"; exit 1; fi

SR=$OH_OUT/obj/third_party/musl/usr
ML=$SR/lib/arm-linux-ohos
SYS_LIB=$OH_OUT/packages/phone/system/lib
SYS_LIB_SDK=$SYS_LIB/platformsdk

mkdir -p $O

echo "=========================================="
echo "  apk_installer compilation (ARM32)"
echo "=========================================="

# Include paths
A="${AOSP_ROOT:-/home/HanBingChen/aosp}"
INC="-I$ADAPTER/framework/package-manager/jni \
-I$OH/foundation/bundlemanager/bundle_framework/interfaces/inner_api/appexecfwk_base/include \
-I$OH/foundation/bundlemanager/bundle_framework/services/bundlemgr/include \
-I$OH/foundation/bundlemanager/bundle_framework/services/bundlemgr/include/installd \
-I$OH/foundation/bundlemanager/bundle_framework/interfaces/inner_api/appexecfwk_core/include"

# Dynamically add all BMS subdirectory includes
# Recursively add ALL BMS include directories + common log/utils
BMS_INC=$(find $OH/foundation/bundlemanager/bundle_framework -type d -name 'include' 2>/dev/null | grep -v test | sed 's/^/-I/' | tr '\n' ' ')
# Also add BMS subdirs (quick_fix, aot, etc. that contain headers without 'include' dir)
BMS_INC="$BMS_INC $(find $OH/foundation/bundlemanager/bundle_framework/services/bundlemgr/include -mindepth 1 -type d 2>/dev/null | grep -v test | sed 's/^/-I/' | tr '\n' ' ')"
BMS_INC="$BMS_INC $(find $OH/foundation/bundlemanager/bundle_framework/interfaces/inner_api/appexecfwk_base/include -mindepth 1 -type d 2>/dev/null | sed 's/^/-I/' | tr '\n' ' ')"
INC="$INC $BMS_INC
-I$OH/third_party/zlib/contrib/minizip \
-I$OH/third_party/zlib \
-I$OH/third_party/openssl/include \
-I$OH_OUT/obj/third_party/openssl/build_all_generated/include \
-I$OH/base/hiviewdfx/hilog/interfaces/native/innerkits/include \
-I$OH/commonlibrary/c_utils/base/include \
-I$OH/foundation/communication/ipc/interfaces/innerkits/ipc_core/include \
-I$OH/foundation/ability/ability_base/interfaces/kits/native/want/include \
-I$OH/foundation/ability/ability_base/interfaces/kits/native/uri/include \
-I$OH/foundation/ability/ability_base/interfaces/inner_api/base/include \
-I$OH/foundation/ability/ability_base/interfaces/inner_api/uri/include \
-I$OH_OUT/innerkits/ohos-arm/ability_base/want/include \
-I$A/frameworks/base/libs/androidfw/include \
-I$A/system/core/include \
-I$A/system/core/libutils/include \
-I$A/system/logging/liblog/include \
-I$A/system/libbase/include \
-I$A/system/incremental_delivery/incfs/util/include \
-I$A/system/core/libutils/include \
-I$OH/foundation/bundlemanager/bundle_framework/interfaces/inner_api/appexecfwk_core/include/bundlemgr \
-I$OH/utils/native/base/include \
-I$OH/commonlibrary/c_utils/base/include \
-I$OH/foundation/communication/ipc/interfaces/innerkits/ipc_core/include \
-I$A/external/fmtlib/include \
-I$A/frameworks/native/include \
-I$OH/third_party/json/include \
-I$OH/base/security/access_token/interfaces/innerkits/accesstoken/include \
-I$OH/base/security/access_token/interfaces/innerkits/token_setproc/include"

BC=$ADAPTER/framework/appspawn-x/bionic_compat/include
CFLAGS="--target=arm-linux-ohos --sysroot=$SR -I$SR/include/arm-linux-ohos \
-fPIC -O2 -std=c++17 -D__OHOS__ \
-include $BC/libcxx_compat.h -I$BC \
-include sys/types.h \
-Wno-unused-parameter -Wno-missing-field-initializers -Wno-error -Wno-macro-redefined -Wno-c++11-narrowing"

SRCS="$ADAPTER/framework/package-manager/jni/apk_manifest_parser.cpp \
$ADAPTER/framework/package-manager/jni/apk_bundle_parser.cpp \
$ADAPTER/framework/package-manager/jni/apk_installer.cpp \
$ADAPTER/framework/package-manager/jni/permission_mapper.cpp \
$ADAPTER/framework/package-manager/jni/apk_signature_verifier.cpp"

# Compile
TMP=/tmp/apk_installer_build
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

# Link as shared library
echo -n "  Linking libapk_installer.so... "
OBJ=$(ls $TMP/*.o 2>/dev/null | tr '\n' ' ')
LIBS="-L$ML -L$SYS_LIB -L$SYS_LIB_SDK \
-lc -ldl \
-lhilog -lcrypto_openssl.z -lssl_openssl.z \
-Wl,--unresolved-symbols=ignore-all"

if $CXX --target=arm-linux-ohos -B$ML -shared -fPIC $OBJ $LIBS -o $O/libapk_installer.so 2>$TMP/link.err; then
    echo "OK"
    sz=$(ls -lh $O/libapk_installer.so | awk '{print $5}')
    echo "  ✅ libapk_installer.so: $sz"
else
    echo "FAIL"
    head -5 $TMP/link.err | sed 's/^/    /'
fi

echo ""
ls -lh $O/libapk_installer.so 2>/dev/null
