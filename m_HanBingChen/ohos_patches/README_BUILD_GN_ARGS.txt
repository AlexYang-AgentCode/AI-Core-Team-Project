OH Build GN Args for weekly_20260302
=====================================

Required --gn-args for successful compilation:

  allow_sanitize_debug=true          # Bypass CFI sanitizer assertion (dayu210 test modules)
  treat_warnings_as_errors=false     # Disable -Werror (weekly_20260302 has format string bugs fixed in later releases)

Full build command:
  ./build.sh --product-name dayu210 --ccache \
      --gn-args 'allow_sanitize_debug=true treat_warnings_as_errors=false' \
      --build-target abilityms \
      --build-target libappms \
      --build-target scene_session_manager \
      --build-target scene_session \
      --build-target libbms

irtoc segfault workaround:
  The irtoc tool segfaults when processing interpreter_inline.bc, blocking
  libarkruntime.so compilation. Our 5 target modules depend on it indirectly
  (abilityms -> libark_jsruntime.so -> libarkruntime.so).

  Solution: Use the device's libarkruntime.so (from D:\code\adapter\out\device\system\lib64\)
  instead of compiling it. Upload to:
    ~/oh/out/rk3588/arkcompiler/runtime_core/libarkruntime.so
    ~/oh/out/rk3588/lib.unstripped/arkcompiler/runtime_core/libarkruntime.so

  Do NOT use runtime_core_enable_codegen=false -- it causes
  "SetupLLVMDispatchTableImpl undeclared" errors in interpreter_impl.cpp.

musl SYS_* fix:
  Before first build (or after GN regen), run:
    bash ~/adapter/build/oh_build_patches/musl_syscall_fix.sh ~/oh/out/rk3588
  Then use --fast-rebuild if musl was the only failure.
