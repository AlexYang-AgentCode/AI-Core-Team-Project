#!/bin/bash
# oh_full_build.sh - One-shot OH build wrapper
# Handles the musl syscall.h generation order issue automatically.
#
# Usage: oh_full_build.sh [--clean]
#   --clean: Delete out/rk3588 before building (full rebuild)

set -e
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/config.sh"

OH_OUT="$OH_ROOT/out/rk3588"

# Parse args
CLEAN=false
for arg in "$@"; do
    case "$arg" in
        --clean) CLEAN=true ;;
    esac
done

if [ "$CLEAN" = true ]; then
    echo "[oh_full_build] Cleaning out/rk3588..."
    rm -rf "$OH_OUT"
fi

# Step 1: Run build.sh (GN + ninja). First run may fail on musl.
echo "[oh_full_build] Starting build..."
cd "$OH_ROOT"
set +e
./build.sh --product-name dayu210 --ccache     --gn-args allow_sanitize_debug=true     --build-target abilityms     --build-target libappms     --build-target scene_session_manager     --build-target scene_session     --build-target libbms
BUILD_RC=$?
set -e

if [ $BUILD_RC -eq 0 ]; then
    echo "[oh_full_build] Build succeeded on first attempt!"
    exit 0
fi

# Check if it's the musl SYS_* issue
if grep -q 'SYS_futex_time64\|SYS_mmap\|SYS_openat' "$OH_OUT/error.log" 2>/dev/null; then
    echo "[oh_full_build] Detected musl SYS_* issue, applying fix..."
    bash "$SCRIPT_DIR/oh_build_patches/musl_syscall_fix.sh" "$OH_OUT"
    
    echo "[oh_full_build] Retrying with --fast-rebuild..."
    ./build.sh --product-name dayu210 --ccache         --gn-args allow_sanitize_debug=true --fast-rebuild         --build-target abilityms         --build-target libappms         --build-target scene_session_manager         --build-target scene_session         --build-target libbms
    echo "[oh_full_build] Build succeeded after musl fix!"
else
    echo "[oh_full_build] Build failed with non-musl error. Check $OH_OUT/error.log"
    exit 1
fi
