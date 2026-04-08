#!/bin/bash
# apply_all.sh - Apply all ninja patches after GN gen
# Run this after build.sh (without --fast-rebuild) regenerates toolchain.ninja
set -e
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
echo '[ninja_patches] Applying irtoc patch...'
bash "$SCRIPT_DIR/patch_irtoc.sh"
echo '[ninja_patches] Applying arkruntime phony...'
bash "$SCRIPT_DIR/patch_arkruntime.sh"
echo '[ninja_patches] Applying ani_helpers phony...'
bash "$SCRIPT_DIR/patch_ani_helpers.sh"
echo '[ninja_patches] All patches applied'
