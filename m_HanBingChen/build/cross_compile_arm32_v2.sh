#!/bin/bash
# ==========================================================================
# new-dex2oat: Full native cross-compilation of ALL Android base libraries
# Target: arm-linux-ohos (musl, ARM32), DAYU200 RK3568
# Isolation: all output in ~/new-dex2oat/, no modification to existing artifacts
# ART_DEFS aligned to Soong defaults: CMC + GENERATIONAL_CC + TLAB + COMPACT_DEX
# ==========================================================================
set -o pipefail

OH=~/oh; A=~/aosp; ADAPTER=~/adapter; WD=~/new-dex2oat
OUT=$WD/out; LOG=$WD/log; OBJ=$WD/obj
OH_OUT=$OH/out/rk3568; SR=$OH_OUT/obj/third_party/musl/usr
OH_SYSLIB=$SR/lib/arm-linux-ohos
BC=$ADAPTER/framework/appspawn-x/bionic_compat/include
BC_SRC=$ADAPTER/framework/appspawn-x/bionic_compat/src
OH_PLATFORMSDK=$OH_OUT/packages/phone/system/lib/platformsdk

# Toolchain
CXX=$OH/prebuilts/clang/ohos/linux-x86_64/llvm/bin/clang++
CC=$OH/prebuilts/clang/ohos/linux-x86_64/llvm/bin/clang
READELF=$OH/prebuilts/clang/ohos/linux-x86_64/llvm/bin/llvm-readelf
NM=$OH/prebuilts/clang/ohos/linux-x86_64/llvm/bin/llvm-nm
BUILTINS=$OH/prebuilts/clang/ohos/linux-x86_64/llvm/lib/clang/15.0.4/lib/arm-linux-ohos/libclang_rt.builtins.a

# Common flags
WARN="-Wno-unused-parameter -Wno-format -Wno-sign-compare -Wno-missing-field-initializers"
WARN="$WARN -Wno-c99-designator -Wno-gnu-designator -Wno-extern-c-compat"
WARN="$WARN -Wno-deprecated-declarations -Wno-c++11-narrowing -Wno-error"
CB="--target=arm-linux-ohos --sysroot=$SR -I$SR/include/arm-linux-ohos -fPIC -O2"
CB="$CB -D__OHOS__ -D_GNU_SOURCE -D_POSIX_SOURCE $WARN"
CXXF="$CXX $CB -include $BC/libcxx_compat.h -I$BC -std=c++17"
CF="$CC $CB -std=c11 -D__ANDROID_API__=34 -DPAGE_SIZE=4096"
ASF="$CC --target=arm-linux-ohos --sysroot=$SR -I$SR/include/arm-linux-ohos -fPIC"
LNK="$CXX --target=arm-linux-ohos -B$OH_SYSLIB -L$OH_SYSLIB -L$OUT -L$OH_PLATFORMSDK -shared -fPIC"

# ALIGNED ART_DEFS (Soong defaults)
ART_DEFS="-DART_ARM32_SUPPRESS_LOCKFREE_ASSERT -DNDEBUG -DANDROID_HOST_MUSL"
ART_DEFS="$ART_DEFS -DART_USE_READ_BARRIER=1 -DART_READ_BARRIER_TYPE_IS_BAKER=1"
ART_DEFS="$ART_DEFS -DART_FORCE_USE_READ_BARRIER=1"
ART_DEFS="$ART_DEFS -DART_STACK_OVERFLOW_GAP_arm=8192 -DART_STACK_OVERFLOW_GAP_arm64=8192"
ART_DEFS="$ART_DEFS -DART_STACK_OVERFLOW_GAP_riscv64=8192 -DART_STACK_OVERFLOW_GAP_x86=8192"
ART_DEFS="$ART_DEFS -DART_STACK_OVERFLOW_GAP_x86_64=8192"
ART_DEFS="$ART_DEFS -DART_TARGET -DART_TARGET_LINUX -DART_BASE_ADDRESS=0x70000000"
ART_DEFS="$ART_DEFS -DIMT_SIZE=43"
ART_DEFS="$ART_DEFS -DART_DEFAULT_GC_TYPE_IS_CMC -DART_USE_GENERATIONAL_CC=1"
ART_DEFS="$ART_DEFS -DART_USE_TLAB=1 -DART_DEFAULT_COMPACT_DEX_LEVEL=fast"
ART_DEFS="$ART_DEFS -DUSE_D8_DESUGAR=1"

ART_INC="-I$A/art -I$A/art/libdexfile -I$A/art/libartbase -I$A/art/runtime"
ART_INC="$ART_INC -I$A/art/libartpalette/include -I$A/art/libdexfile/external/include"
ART_INC="$ART_INC -I$A/art/libprofile -I$A/art/libelffile"
ART_INC="$ART_INC -I$A/libnativehelper/include_jni -I$A/libnativehelper/include"
ART_INC="$ART_INC -I$A/libnativehelper/header_only_include"
ART_INC="$ART_INC -I$A/system/logging/liblog/include -I$A/system/libbase/include"
ART_INC="$ART_INC -I$A/system/core/include -I$A/system/core/libcutils/include"
ART_INC="$ART_INC -I$A/system/core/libutils/include"
ART_INC="$ART_INC -I$A/external/fmtlib/include -I$A/external/lz4/lib -I$A/external/zlib"
ART_INC="$ART_INC -I$A/system/libziparchive/include -I$A/external/vixl/src"
ART_INC="$ART_INC -I$A/frameworks/native/include -I$A/external/tinyxml2"
ART_INC="$ART_INC -I$A/system/unwinding/libunwindstack/include"
ART_INC="$ART_INC -I$A/system/unwinding/libbacktrace/include"
ART_INC="$ART_INC -I$WD -I$A/external/dlmalloc -I$A/external/cpu_features/include"
ART_INC="$ART_INC -I$A/art/cmdline -I$A/art/libelffile"
ART_INC="$ART_INC -I$A/external/googletest/googletest/include"
ART_INC="$ART_INC -I$A/libnativehelper/include_platform_header_only"
ART_INC="$ART_INC -I$A/art/libnativeloader/include -I$A/art/libnativebridge/include"
ART_INC="$ART_INC -I$A/system/libziparchive/incfs_support/include"
ART_INC="$ART_INC -I$A/art/odrefresh/include"

mkdir -p "$OUT" "$LOG" "$OBJ"
rm -f "$LOG"/*.err "$LOG"/*.txt 2>/dev/null
TOTAL_OK=0; TOTAL_FAIL=0; LIBS_OK=""; LIBS_FAIL=""

# ==========================================================================
# Build function: bld <name> <extra_cflags> <link_libs> <sources...>
# ==========================================================================
bld() {
    local NAME=$1 FLAGS=$2 LIBS=$3; shift 3
    local D=$OBJ/$NAME; mkdir -p "$D"; rm -f "$D"/*.o 2>/dev/null
    local ok=0 fl=0 fails=""

    for s in "$@"; do
        [ ! -f "$s" ] && continue
        local b ext comp
        b=$(basename "$s"); b=${b%.*}; ext=${s##*.}
        comp=$CXXF
        [ "$ext" = "c" ] && comp=$CF
        if [ "$ext" = "S" ]; then
            if $ASF $FLAGS -c -o "$D/$b.o" "$s" 2>>"$LOG/${NAME}_compile.err"; then
                ok=$((ok+1))
            else fl=$((fl+1)); fails="$fails $b"; fi
        else
            if $comp $FLAGS -c -o "$D/$b.o" "$s" 2>>"$LOG/${NAME}_compile.err"; then
                ok=$((ok+1))
            else fl=$((fl+1)); fails="$fails $b"; fi
        fi
    done

    local total=$((ok+fl))
    local OB
    OB=$(ls "$D"/*.o 2>/dev/null | tr "\n" " ")
    if [ -z "$OB" ]; then
        echo "  FAIL lib$NAME: 0 objects"
        LIBS_FAIL="$LIBS_FAIL lib$NAME"
        TOTAL_FAIL=$((TOTAL_FAIL+1))
        return 1
    fi

    # Strict link
    if $LNK -o "$OUT/lib$NAME.so" $OB -lc $LIBS $BUILTINS 2>"$LOG/${NAME}_link.err"; then
        local sz
        sz=$(ls -lh "$OUT/lib$NAME.so" | awk '{print $5}')
        if [ $fl -eq 0 ]; then
            echo "  OK  lib$NAME.so $ok/$total ($sz)"
        else
            echo "  WARN lib$NAME.so $ok/$total ($sz) [FAIL:$fails]"
        fi
        LIBS_OK="$LIBS_OK lib$NAME($sz)"
        TOTAL_OK=$((TOTAL_OK+1))
        return 0
    else
        echo "  LINK-FAIL lib$NAME ($ok/$total compiled)"
        head -3 "$LOG/${NAME}_link.err" | sed 's/^/    /'
        LIBS_FAIL="$LIBS_FAIL lib$NAME"
        TOTAL_FAIL=$((TOTAL_FAIL+1))
        return 1
    fi
}

echo "================================================================"
echo "  new-dex2oat: Full Native Cross-Compilation (CMC aligned)"
echo "  Output: $OUT"
echo "================================================================"

# ==================================================================
# LAYER 0: bionic_compat
# ==================================================================
echo ""
echo "--- Layer 0: bionic_compat ---"
bld bionic_compat \
    "-I$OH/base/startup/init/interfaces/innerkits/include/syspara -DPARAM_VALUE_LEN_MAX=96 -nostdinc++ -Wno-constant-conversion" \
    "-L$OH_PLATFORMSDK -lbegetutil.z" \
    "$BC_SRC/system_properties.cpp" "$BC_SRC/malloc_compat.cpp" \
    "$BC_SRC/fdsan_stubs.cpp" "$BC_SRC/misc_compat.cpp" "$BC_SRC/sync_builtins.c"

# ==================================================================
# LAYER 1: Standalone libs (no AOSP inter-deps)
# ==================================================================
echo ""
echo "--- Layer 1: Standalone libs ---"

LOG_SRCS="$A/system/logging/liblog/log_event_list.cpp
$A/system/logging/liblog/log_event_write.cpp
$A/system/logging/liblog/logger_name.cpp
$A/system/logging/liblog/logger_read.cpp
$A/system/logging/liblog/logger_write.cpp
$A/system/logging/liblog/logprint.cpp
$A/system/logging/liblog/properties.cpp
$A/system/logging/liblog/event_tag_map.cpp
$A/system/logging/liblog/log_time.cpp"
bld log \
    "-I$A/system/logging/liblog/include -I$A/system/libbase/include -I$A/system/core/libcutils/include -I$A/system/core/include -DLIBLOG_LOG_TAG=1006 -DSNET_EVENT_LOG_TAG=1397638484" \
    "-lbionic_compat" \
    $LOG_SRCS

bld lz4 \
    "-I$A/external/lz4/lib" \
    "-lbionic_compat" \
    "$A/external/lz4/lib/lz4.c" "$A/external/lz4/lib/lz4hc.c" \
    "$A/external/lz4/lib/lz4frame.c" "$A/external/lz4/lib/xxhash.c"

bld tinyxml2 \
    "-I$A/external/tinyxml2" \
    "-lbionic_compat" \
    "$A/external/tinyxml2/tinyxml2.cpp"

# ==================================================================
# LAYER 2: libbase
# ==================================================================
echo ""
echo "--- Layer 2: libbase ---"
BASE_SRCS="$A/system/libbase/abi_compatibility.cpp
$A/system/libbase/chrono_utils.cpp
$A/system/libbase/cmsg.cpp
$A/system/libbase/errors_unix.cpp
$A/system/libbase/file.cpp
$A/system/libbase/hex.cpp
$A/system/libbase/logging.cpp
$A/system/libbase/mapped_file.cpp
$A/system/libbase/parsebool.cpp
$A/system/libbase/parsenetaddress.cpp
$A/system/libbase/posix_strerror_r.cpp
$A/system/libbase/process.cpp
$A/system/libbase/properties.cpp
$A/system/libbase/stringprintf.cpp
$A/system/libbase/strings.cpp
$A/system/libbase/threads.cpp"
bld base \
    "-I$A/system/libbase/include -I$A/system/logging/liblog/include -I$A/system/core/include -I$A/system/core/libcutils/include -I$A/external/fmtlib/include -DANDROID_BASE_UNIQUE_FD_DISABLE_FDSAN" \
    "-lbionic_compat -llog" \
    $BASE_SRCS

# ==================================================================
# LAYER 3: Mid-level libs
# ==================================================================
echo ""
echo "--- Layer 3: Mid-level libs ---"

CUTILS_SRCS="$A/system/core/libcutils/config_utils.cpp
$A/system/core/libcutils/hashmap.cpp
$A/system/core/libcutils/iosched_policy.cpp
$A/system/core/libcutils/load_file.cpp
$A/system/core/libcutils/native_handle.cpp
$A/system/core/libcutils/properties.cpp
$A/system/core/libcutils/record_stream.cpp
$A/system/core/libcutils/socket_inaddr_any_server_unix.cpp
$A/system/core/libcutils/socket_local_client_unix.cpp
$A/system/core/libcutils/socket_local_server_unix.cpp
$A/system/core/libcutils/socket_network_client_unix.cpp
$A/system/core/libcutils/sockets_unix.cpp
$A/system/core/libcutils/sockets.cpp
$A/system/core/libcutils/str_parms.cpp
$A/system/core/libcutils/threads.cpp"
bld cutils \
    "-I$A/system/core/libcutils/include -I$A/system/logging/liblog/include -I$A/system/libbase/include -I$A/system/core/include -I$A/external/fmtlib/include" \
    "-lbionic_compat -llog -lbase" \
    $CUTILS_SRCS

UTILS_SRCS="$A/system/core/libutils/Errors.cpp
$A/system/core/libutils/FileMap.cpp
$A/system/core/libutils/JenkinsHash.cpp
$A/system/core/libutils/LightRefBase.cpp
$A/system/core/libutils/Looper.cpp
$A/system/core/libutils/NativeHandle.cpp
$A/system/core/libutils/Printer.cpp
$A/system/core/libutils/RefBase.cpp
$A/system/core/libutils/SharedBuffer.cpp
$A/system/core/libutils/StopWatch.cpp
$A/system/core/libutils/String8.cpp
$A/system/core/libutils/String16.cpp
$A/system/core/libutils/StrongPointer.cpp
$A/system/core/libutils/SystemClock.cpp
$A/system/core/libutils/Threads.cpp
$A/system/core/libutils/Timers.cpp
$A/system/core/libutils/Tokenizer.cpp
$A/system/core/libutils/Unicode.cpp
$A/system/core/libutils/VectorImpl.cpp"
bld utils \
    "-I$A/system/core/libutils/include -I$A/system/core/libcutils/include -I$A/system/logging/liblog/include -I$A/system/libbase/include -I$A/system/core/include -I$A/system/core/libprocessgroup/include -I$A/system/core/libvndksupport/include -I$A/external/fmtlib/include" \
    "-lbionic_compat -llog -lbase -lcutils" \
    $UTILS_SRCS

bld nativehelper \
    "-I$A/libnativehelper/include -I$A/libnativehelper/include_jni -I$A/libnativehelper/header_only_include -I$A/system/logging/liblog/include -I$A/system/libbase/include -I$A/system/core/include" \
    "-lbionic_compat -llog" \
    "$A/libnativehelper/JNIHelp.c" "$A/libnativehelper/JniInvocation.c" \
    "$A/libnativehelper/JniConstants.c" "$A/libnativehelper/JNIPlatformHelp.c" \
    "$A/libnativehelper/DlHelp.c" "$A/libnativehelper/ExpandableString.c"

# libziparchive - FULL (including zip_archive.cc with OpenArchive etc.)
bld ziparchive \
    "-I$A/system/libziparchive/include -I$A/system/libziparchive/incfs_support/include -I$A/system/libbase/include -I$A/system/logging/liblog/include -I$A/system/core/include -I$A/external/zlib -Wno-incompatible-pointer-types-discards-qualifiers -DZLIB_CONST" \
    "-lbionic_compat -llog -lbase -llz4 -lz" \
    "$A/system/libziparchive/zip_archive.cc" \
    "$A/system/libziparchive/zip_archive_stream_entry.cc" \
    "$A/system/libziparchive/zip_cd_entry_map.cc" \
    "$A/system/libziparchive/zip_writer.cc"

# ==================================================================
# LAYER 4: ART sub-libraries
# ==================================================================
echo ""
echo "--- Layer 4: ART sub-libraries ---"

bld sigchain \
    "$ART_DEFS $ART_INC -fno-rtti -DHAVE_SIGCHAIN" \
    "-lbionic_compat -llog" \
    "$A/art/sigchainlib/sigchain.cc"

bld artbase \
    "$ART_DEFS $ART_INC -fno-rtti" \
    "-lbionic_compat -llog -lbase" \
    $(ls "$A/art/libartbase/base/"*.cc | grep -v test | grep -v windows | grep -v fuchsia)

bld dexfile \
    "$ART_DEFS $ART_INC -fno-rtti" \
    "-lbionic_compat -llog -lbase -lartbase -llz4 -lziparchive -lz" \
    $(ls "$A/art/libdexfile/dex/"*.cc | grep -v test)

bld artpalette \
    "$ART_DEFS $ART_INC -fno-rtti" \
    "-lbionic_compat -llog -lbase" \
    "$A/art/libartpalette/apex/palette.cc"

# libprofile (NEW)
bld profile \
    "$ART_DEFS $ART_INC -fno-rtti" \
    "-lbionic_compat -llog -lbase -lartbase -ldexfile -lziparchive -lz" \
    "$A/art/libprofile/profile/profile_compilation_info.cc" \
    "$A/art/libprofile/profile/profile_boot_info.cc"

# libelffile (NEW)
bld elffile \
    "$ART_DEFS $ART_INC -fno-rtti -I$A/external/lzma/C" \
    "-lbionic_compat -llog -lbase -lartbase -ldexfile -llz4" \
    $(find "$A/art/libelffile" -name "*.cc" | grep -v test | sort)

# VIXL
echo ""
echo "--- Layer 4: VIXL ---"
VIXL_FILES=$(find "$A/external/vixl/src" -name "*.cc" \
    -not -name "*test*" -not -path "*/test/*" \
    -not -name "*example*" -not -name "*bench*" \
    -not -name "*aarch64*" | sort)
bld vixl \
    "-I$A/external/vixl/src -DVIXL_INCLUDE_TARGET_A32" \
    "-lbionic_compat" \
    $VIXL_FILES

# ==================================================================
# LAYER 5: libunwindstack, libnativebridge, libnativeloader
# ==================================================================
echo ""
echo "--- Layer 5: unwindstack, nativebridge, nativeloader ---"

# libunwindstack (NEW - native compile)
UNWIND_FILES=$(find "$A/system/unwinding/libunwindstack" -name "*.cpp" \
    -not -name "*test*" -not -name "*fuzz*" -not -name "*bench*" \
    -not -path "*/tools/*" -not -path "*/utils/*" \
    -not -name "LogAndroid.cpp" | sort)
bld unwindstack \
    "-I$A/system/unwinding/libunwindstack/include -I$A/system/unwinding/libunwindstack -I$A/system/libbase/include -I$A/system/logging/liblog/include -I$A/system/core/include -I$A/external/lz4/lib -I$A/external/lzma/C -I$A/external/zstd/lib -I$A/system/libprocinfo/include -Wno-attributes" \
    "-lbionic_compat -llog -lbase -llz4 -ldl" \
    $UNWIND_FILES "$A/system/unwinding/libunwindstack/LogStdout.cpp"

# libnativebridge (NEW - native compile)
bld nativebridge \
    "-I$A/art/libnativebridge/include -I$A/libnativehelper/include_jni -I$A/system/logging/liblog/include -I$A/system/libbase/include -I$A/system/core/include" \
    "-lbionic_compat -llog -lbase -ldl" \
    "$A/art/libnativebridge/native_bridge.cc"

# libnativeloader (NEW - native compile)
bld nativeloader \
    "-I$A/art/libnativeloader/include -I$A/art/libnativebridge/include -I$A/art/libnativeloader -I$A/system/logging/liblog/include -I$A/system/libbase/include -I$A/system/core/include -I$A/libnativehelper/include_jni -I$A/libnativehelper/include -I$A/libnativehelper/header_only_include -I$A/external/fmtlib/include" \
    "-lbionic_compat -llog -lbase -lnativehelper -lnativebridge -ldl" \
    "$A/art/libnativeloader/native_loader.cpp" \
    "$A/art/libnativeloader/native_loader_namespace.cpp" \
    "$A/art/libnativeloader/library_namespaces.cpp" \
    "$A/art/libnativeloader/public_libraries.cpp"

# ==================================================================
# LAYER 5.5: OH stubs (minimal - only genuinely OH-incompatible APIs)
# ==================================================================
echo ""
echo "--- Layer 5.5: OH stubs ---"
bld oh_stubs "" "-lbionic_compat" "$BC_SRC/art_runtime_stubs.cpp"

# ==================================================================
# LAYER 6: libart.so
# ==================================================================
echo ""
echo "--- Layer 6: libart.so ---"

RT_FILES=$(find "$A/art/runtime" -name "*.cc" \
    -not -name "*test*" -not -path "*/test/*" -not -name "*gtest*" \
    -not -name "*fuzzer*" -not -name "*bench*" \
    -not -name "*_android.cc" \
    -not -path "*/arch/arm64/*" -not -path "*/arch/x86/*" \
    -not -path "*/arch/x86_64/*" -not -path "*/arch/riscv64/*" \
    -not -name "monitor_pool.cc" -not -name "statsd.cc" \
    -not -name "mark_compact.cc" -not -name "nterp.cc" | sort)

ARM_CC=$(find "$A/art/runtime/arch/arm" -name "*.cc" -not -name "*test*" 2>/dev/null | sort)

ASM_FILES="$A/art/runtime/arch/arm/quick_entrypoints_arm.S
$A/art/runtime/arch/arm/jni_entrypoints_arm.S
$A/art/runtime/arch/arm/memcmp16_arm.S"

ASM_EXTRA="-I$A/art/runtime -I$A/art/runtime/arch/arm -I$A/art/runtime/arch"
ASM_EXTRA="$ASM_EXTRA -I$A/art/runtime/interpreter -I$A/art/libartbase -I$WD"
ASM_EXTRA="$ASM_EXTRA -DART_TARGET -DNDEBUG -DANDROID_HOST_MUSL -DART_ENABLE_CODEGEN_arm"
ASM_EXTRA="$ASM_EXTRA -DART_DEFAULT_GC_TYPE_IS_CMC -DART_STACK_OVERFLOW_GAP_arm=8192 -DIMT_SIZE=43"

D=$OBJ/art; mkdir -p "$D"; rm -f "$D"/*.o 2>/dev/null
art_ok=0; art_fl=0

echo "  Compiling ART runtime sources..."
for s in $RT_FILES $ARM_CC; do
    b=$(basename "$s" .cc)
    if $CXXF $ART_DEFS $ART_INC -fno-rtti -I$BC_SRC -c "$s" -o "$D/$b.o" 2>>"$LOG/art_compile.err"; then
        art_ok=$((art_ok+1))
    else
        art_fl=$((art_fl+1))
        echo "FAIL: $b" >> "$LOG/art_failed.txt"
    fi
done

for s in $ASM_FILES; do
    b=$(basename "$s" .S)
    if $ASF $ASM_EXTRA -c "$s" -o "$D/$b.o" 2>>"$LOG/art_compile.err"; then
        art_ok=$((art_ok+1))
    else
        art_fl=$((art_fl+1))
        echo "FAIL: $b" >> "$LOG/art_failed.txt"
    fi
done

echo "  ART compile: $art_ok OK, $art_fl FAIL"
[ -f "$LOG/art_failed.txt" ] && cat "$LOG/art_failed.txt"

OB=$(ls "$D"/*.o 2>/dev/null | tr "\n" " ")
ART_LINK_LIBS="-Wl,-Bsymbolic -lbionic_compat -llog -lbase -lcutils -lutils"
ART_LINK_LIBS="$ART_LINK_LIBS -lnativehelper -lsigchain -ldexfile -lartbase -lartpalette"
ART_LINK_LIBS="$ART_LINK_LIBS -lvixl -llz4 -lziparchive -lz -loh_stubs -ldl -lpthread"

echo "  Linking libart.so (strict)..."
if $LNK -o "$OUT/libart.so" $OB -lc $ART_LINK_LIBS $BUILTINS 2>"$LOG/art_link.err"; then
    sz=$(ls -lh "$OUT/libart.so" | awk '{print $5}')
    echo "  OK  libart.so ($sz) [$art_ok/$((art_ok+art_fl))]"
    LIBS_OK="$LIBS_OK libart($sz)"
    TOTAL_OK=$((TOTAL_OK+1))
else
    echo "  LINK-FAIL libart.so"
    tail -5 "$LOG/art_link.err"
    LIBS_FAIL="$LIBS_FAIL libart"
    TOTAL_FAIL=$((TOTAL_FAIL+1))
fi

# ==================================================================
# LAYER 7: libandroid_runtime (trimmed)
# ==================================================================
echo ""
echo "--- Layer 7: libandroid_runtime ---"

AR_INC="-I$A/frameworks/base/core/jni -I$A/frameworks/base/core/jni/include"
AR_INC="$AR_INC -I$A/frameworks/base/include -I$A/frameworks/base/native/include"
AR_INC="$AR_INC -I$A/frameworks/base/libs/androidfw/include"
AR_INC="$AR_INC -I$A/frameworks/base/libs/hwui/apex/include"
AR_INC="$AR_INC -I$A/frameworks/native/include -I$A/frameworks/native/libs/binder/include"
AR_INC="$AR_INC -I$A/frameworks/native/libs/input/include"
AR_INC="$AR_INC -I$A/frameworks/native/libs/gui/include"
AR_INC="$AR_INC -I$A/frameworks/native/libs/ui/include"
AR_INC="$AR_INC -I$A/frameworks/native/libs/nativewindow/include"
AR_INC="$AR_INC -I$A/frameworks/native/libs/arect/include"
AR_INC="$AR_INC -I$A/frameworks/native/libs/math/include"
AR_INC="$AR_INC -I$A/system/logging/liblog/include -I$A/system/libbase/include"
AR_INC="$AR_INC -I$A/system/core/include -I$A/system/core/libcutils/include"
AR_INC="$AR_INC -I$A/system/core/libutils/include -I$A/system/core/libsystem/include"
AR_INC="$AR_INC -I$A/libnativehelper/include_jni -I$A/libnativehelper/include"
AR_INC="$AR_INC -I$A/libnativehelper/header_only_include"
AR_INC="$AR_INC -I$A/libnativehelper/include_platform_header_only"
AR_INC="$AR_INC -I$A/libnativehelper/include_platform"
AR_INC="$AR_INC -I$A/external/fmtlib/include"
AR_INC="$AR_INC -I$A/art/runtime -I$A/art/libdexfile/external/include"
AR_INC="$AR_INC -fno-rtti"

RT_DIR=$A/frameworks/base/core/jni
bld android_runtime "$AR_INC" \
    "-lbionic_compat -llog -lbase -lcutils -lutils -lnativehelper -ldl" \
    "$RT_DIR/AndroidRuntime.cpp" "$RT_DIR/core_jni_helpers.cpp" \
    "$RT_DIR/android_os_SystemProperties.cpp" "$RT_DIR/android_os_SystemClock.cpp" \
    "$RT_DIR/android_os_MessageQueue.cpp" "$RT_DIR/android_os_Parcel.cpp" \
    "$RT_DIR/android_os_Debug.cpp" "$RT_DIR/android_os_Trace.cpp" \
    "$RT_DIR/android_util_Log.cpp" "$RT_DIR/android_util_EventLog.cpp" \
    "$RT_DIR/android_util_Binder.cpp" "$RT_DIR/android_util_AssetManager.cpp" \
    "$RT_DIR/android_util_Process.cpp" "$RT_DIR/android_util_CharsetUtils.cpp" \
    "$RT_DIR/android_content_res_ApkAssets.cpp" "$RT_DIR/android_content_res_Configuration.cpp" \
    "$RT_DIR/android_app_ActivityThread.cpp" "$RT_DIR/android_app_Activity.cpp" \
    "$RT_DIR/android_animation_PropertyValuesHolder.cpp" \
    "$RT_DIR/android_text_AndroidCharacter.cpp" \
    "$RT_DIR/android_database_CursorWindow.cpp" "$RT_DIR/android_database_SQLiteCommon.cpp" \
    "$RT_DIR/android_database_SQLiteConnection.cpp" "$RT_DIR/android_database_SQLiteGlobal.cpp" \
    "$RT_DIR/android_view_Surface.cpp" "$RT_DIR/android_view_SurfaceControl.cpp" \
    "$RT_DIR/android_view_InputChannel.cpp" "$RT_DIR/android_view_KeyEvent.cpp" \
    "$RT_DIR/android_view_MotionEvent.cpp" \
    "$RT_DIR/android_net_LocalSocketImpl.cpp"

# ==================================================================
# FINAL REPORT
# ==================================================================
echo ""
echo "================================================================"
echo "  FINAL REPORT: $TOTAL_OK OK, $TOTAL_FAIL FAIL"
echo "================================================================"
echo "  OK:  $LIBS_OK"
echo "  FAIL:$LIBS_FAIL"
echo ""
echo "Output libraries:"
ls -lh "$OUT"/lib*.so 2>/dev/null | awk '{print "  " $5 "\t" $NF}'
echo ""
du -sh "$OUT/"
echo ""
echo "--- Dependency Analysis ---"
for lib in "$OUT"/lib*.so; do
    name=$(basename "$lib")
    needed=$($READELF -d "$lib" 2>/dev/null | grep -c "NEEDED" || echo 0)
    undef=$($READELF --dyn-syms "$lib" 2>/dev/null | grep "GLOBAL.*UND" | wc -l)
    echo "  $name: $needed NEEDED, $undef UND"
done
echo ""
echo "Build logs: $LOG/"
