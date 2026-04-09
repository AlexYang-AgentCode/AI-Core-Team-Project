#!/bin/bash
# Generate ARM32 boot image (boot.art + boot.oat + boot.vdex)
# Usage: gen_boot_image.sh [--aosp-root PATH] [--output PATH] [--jars "jar1.jar jar2.jar"]
#
# Prerequisites:
#   1. dex2oat-host must be built: m dex2oat-host libsigchain-host libart-host -j16
#   2. BOOTCLASSPATH jars must exist in adapter/out/aosp_fwk/
#   3. art/runtime/asm_defines.h must NOT exist (or be x86_64 version)

set -e

AOSP_ROOT=${AOSP_ROOT:-$HOME/aosp}
ADAPTER_ROOT=${ADAPTER_ROOT:-$HOME/adapter}
OUTPUT=${OUTPUT:-$ADAPTER_ROOT/out/boot-image}
HOST_OUT=$AOSP_ROOT/out/host/linux-x86
DEX2OAT=$HOST_OUT/bin/dex2oat64
FWK=$ADAPTER_ROOT/out/aosp_fwk

# Parse args
for arg in "$@"; do
    case "$arg" in
        --aosp-root=*) AOSP_ROOT="${arg#*=}"; HOST_OUT=$AOSP_ROOT/out/host/linux-x86; DEX2OAT=$HOST_OUT/bin/dex2oat64;;
        --output=*) OUTPUT="${arg#*=}";;
        --jars=*) CUSTOM_JARS="${arg#*=}";;
    esac
done

# ============================================================
# Pre-flight checks
# ============================================================
echo "=== Boot Image Generator ==="
echo "AOSP root: $AOSP_ROOT"
echo "Output:    $OUTPUT"

# Check dex2oat exists
if [ ! -x "$DEX2OAT" ]; then
    echo "ERROR: dex2oat not found at $DEX2OAT"
    echo "Build it first: cd $AOSP_ROOT && m dex2oat-host -j16"
    exit 1
fi

# Check libsigchain
SIGCHAIN=$HOST_OUT/lib64/libsigchain.so
if [ ! -f "$SIGCHAIN" ]; then
    echo "ERROR: libsigchain.so not found. Build: m libsigchain-host -j16"
    exit 1
fi

# CRITICAL: Check asm_defines.h isolation
ASM_DEFINES=$AOSP_ROOT/art/runtime/asm_defines.h
if [ -f "$ASM_DEFINES" ]; then
    ARCH=$(head -1 "$ASM_DEFINES" | grep -o "ARM32\|x86_64\|auto" || echo "unknown")
    if [ "$ARCH" = "ARM32" ]; then
        echo "WARNING: $ASM_DEFINES is ARM32 version!"
        echo "This WILL cause dex2oat64 to crash."
        echo "Backing up and removing..."
        cp "$ASM_DEFINES" "${ASM_DEFINES}.arm32.bak"
        rm "$ASM_DEFINES"
    fi
fi

# Default jars
if [ -z "$CUSTOM_JARS" ]; then
    JARS="core-oj.jar core-libart.jar"
else
    JARS=$CUSTOM_JARS
fi

# Check jars exist
DEX_ARGS=""
LOC_ARGS=""
for jar in $JARS; do
    if [ ! -f "$FWK/$jar" ]; then
        echo "ERROR: $FWK/$jar not found"
        exit 1
    fi
    DEX_ARGS="$DEX_ARGS --dex-file=$FWK/$jar"
    LOC_ARGS="$LOC_ARGS --dex-location=/system/android/framework/$jar"
done

# ============================================================
# Generate boot image
# ============================================================
mkdir -p "$OUTPUT"

export ANDROID_ROOT=$HOST_OUT
export ANDROID_DATA=/tmp/dex2oat_data_$$
mkdir -p $ANDROID_DATA/dalvik-cache/arm

echo ""
echo "Generating ARM32 boot image..."
echo "  Input jars: $JARS"
echo "  Output: $OUTPUT/boot.{art,oat,vdex}"

LD_LIBRARY_PATH=$HOST_OUT/lib64 \
LD_PRELOAD=$SIGCHAIN \
$DEX2OAT \
    --android-root=$HOST_OUT \
    --instruction-set=arm \
    --host \
    $DEX_ARGS \
    $LOC_ARGS \
    --oat-file=$OUTPUT/boot.oat \
    --image=$OUTPUT/boot.art \
    --base=0x70000000 \
    --runtime-arg -Xms64m \
    --runtime-arg -Xmx512m \
    --compiler-filter=speed

# Cleanup
rm -rf $ANDROID_DATA

# Verify output
echo ""
echo "=== Results ==="
ls -lh $OUTPUT/boot.*
echo ""
file $OUTPUT/boot.oat
echo ""
echo "Done! Deploy to device:"
echo "  hdc shell mkdir -p /system/android/framework/arm"
echo "  hdc file send $OUTPUT/boot.art /system/android/framework/arm/"
echo "  hdc file send $OUTPUT/boot.oat /system/android/framework/arm/"
echo "  hdc file send $OUTPUT/boot.vdex /system/android/framework/arm/"
