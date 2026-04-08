Build Scripts Directory
======================
Updated: 2026-04-08
Target: DAYU200 (RK3568, ARM32) / DAYU600 (UMS9620, ARM64)
Server: oh-build (HanBingChen@1.95.175.212)

This directory contains all build scripts for the adapter project.
Scripts run on the ECS cloud server (~/adapter/build/). Local copy is backup.


1. AOSP Native Cross-Compilation (Category 3)
----------------------------------------------
cross_compile_arm32.sh        ARM32 cross-compile (DAYU200, primary)
                              OH Clang --target=arm-linux-ohos
                              Output: out/native-arm32/ (16 .so, libart 100%)

cross_compile_100pct.sh       ARM64 cross-compile (DAYU600, reference)
                              OH Clang --target=aarch64-linux-ohos
                              Output: out/native/ (16 .so)

2. Adapter C++ Build (Category 5)
---------------------------------
compile_appspawnx.sh          appspawn-x standalone build (4/4, 56K)
                              Bypasses GN due to missing deps paths

compile_apk_installer.sh      libapk_installer.so standalone build (5/5, 343K)
                              Bypasses GN, adapts OH V7 BMS API

3. OH System Services Build (Category 1)
-----------------------------------------
oh_build.sh                   OH build orchestration (patch -> build -> collect)
oh_full_build.sh              OH full build (from scratch)
apply_oh_patches.sh           Apply OH source patches before build
revert_oh_patches.sh          Revert OH patches after build
collect_oh_artifacts.sh       Collect .z.so from OH build output

4. AOSP Java Framework Build (Category 2 & 4)
----------------------------------------------
Android.bp                    AOSP Soong build definition
                              - oh-adapter-framework (java_library)
                              - OHAdapterHelloWorld (android_app)
build_env.sh                  AOSP build environment (source this)
apply_patches.sh              Apply AOSP source patches
auto_build.sh                 AOSP iterative build with auto-sync
save_build_config.sh          Export current build config
synced_repos.txt              AOSP repo sync list (115 projects)

5. Shared Configuration
-----------------------
config.sh                     Shared paths, targets, patch mappings

6. Deployment
-------------
deploy.sh                     Full deploy to device via hdc
push_so.sh                    Push individual .so files to device

7. Patch Directories
--------------------
aosp_build_patches/           AOSP build patches (17 files)
  build_make.patch            Build system trimming
  frameworks_base.patch       Framework build config
  art.patch                   ART build trimming
  modules_*.patch (9)         Disable mainline modules
  external_*.patch (2)        Trim conscrypt/icu
  disabled_bp_files.txt       1309 disabled test Android.bp

oh_build_patches/             OH build patches (5 files)
  ets2abc_config.gni.patch    Disable ETS SDK deps
  app_internal.gni.patch      Disable ace_js2bundle
  libjpeg_turbo_BUILD.gn.patch  Camera visibility fix
  ui_lite_updater_BUILD.gn.patch  Disable graphic_utils_lite
  musl_syscall_fix.sh         Add SYS_* aliases to musl syscall.h

ninja_patches/                Ninja build patches (4 files)
  apply_all.sh                Apply all ninja patches
  patch_arkruntime.sh         Replace libarkruntime with device .so
  patch_ani_helpers.sh        Replace libani_helpers with device .so
  patch_irtoc.sh              Skip irtoc (segfault workaround)

device/                       AOSP custom product definition
  adapter/oh_adapter/         oh_adapter-eng product (minimal, no system_server)

8. Deprecated
-------------
_deprecated/                  Superseded/one-time scripts (safe to delete)
