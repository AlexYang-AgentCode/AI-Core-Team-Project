// bionic_compat/src/art_runtime_stubs.cpp
// Stubs for ART runtime external dependencies that don't exist on OH.
// These resolve link-time symbols that ART expects from Android subsystems.

#include <dlfcn.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <stdlib.h>

extern "C" {

// ============================================================
// 1. libnativeloader stubs
// ============================================================
// ART uses libnativeloader for dlopen with namespace isolation.
// On OH, we use plain dlopen.

struct NativeLoaderNamespace;

void* OpenNativeLibrary(
    void* env,
    int32_t target_sdk_version,
    const char* path,
    void* class_loader,
    const char* caller_location,
    void* library_path,
    bool* needs_native_bridge,
    char** error_msg) {
    (void)env; (void)target_sdk_version; (void)class_loader;
    (void)caller_location; (void)library_path;
    if (needs_native_bridge) *needs_native_bridge = false;
    void* handle = dlopen(path, RTLD_NOW);
    if (!handle && error_msg) {
        const char* err = dlerror();
        *error_msg = err ? strdup(err) : strdup("unknown dlopen error");
    }
    return handle;
}

bool CloseNativeLibrary(void* handle, bool needs_native_bridge, char** error_msg) {
    (void)needs_native_bridge;
    if (dlclose(handle) != 0) {
        if (error_msg) {
            const char* err = dlerror();
            *error_msg = err ? strdup(err) : strdup("dlclose failed");
        }
        return false;
    }
    return true;
}

void NativeLoaderFreeErrorMessage(char* msg) {
    free(msg);
}

struct NativeLoaderNamespace* FindNativeLoaderNamespaceByClassLoader(
    void* env, void* class_loader) {
    (void)env; (void)class_loader;
    return nullptr;
}

void* FindSymbolInNativeLoaderNamespace(
    struct NativeLoaderNamespace* ns, const char* symbol_name) {
    (void)ns;
    return dlsym(RTLD_DEFAULT, symbol_name);
}

struct NativeLoaderNamespace* CreateClassLoaderNamespace(
    void* env,
    int32_t target_sdk_version,
    void* class_loader,
    bool is_shared,
    const char* dex_path,
    const char* library_path,
    const char* permitted_path,
    const char* uses_library_list,
    char** error_msg) {
    (void)env; (void)target_sdk_version; (void)class_loader;
    (void)is_shared; (void)dex_path; (void)library_path;
    (void)permitted_path; (void)uses_library_list; (void)error_msg;
    return nullptr;
}

void InitializeNativeLoader() {}
void ResetNativeLoader() {}

// ============================================================
// 2. libnativebridge stubs
// ============================================================
// Native bridge is for running ARM apps on x86 etc. Not needed on ARM64 OH.

bool NativeBridgeAvailable() { return false; }
bool NativeBridgeInitialized() { return false; }

void* NativeBridgeLoadLibrary(const char* /*libpath*/, int /*flag*/) {
    return nullptr;
}

void* NativeBridgeGetTrampoline(void* /*handle*/, const char* /*name*/,
                                 const char* /*shorty*/, uint32_t /*len*/) {
    return nullptr;
}

bool NativeBridgeIsSupported(const char* /*libpath*/) { return false; }
bool NativeBridgeIsPathSupported(const char* /*path*/) { return false; }

const char* NativeBridgeGetError() { return "native bridge not available on OH"; }

bool NativeBridgeLinkNamespaces(void* /*src*/, void* /*dst*/,
                                 const char* /*shared_libs*/) {
    return false;
}

void* NativeBridgeLoadLibraryExt(const char* /*libpath*/, int /*flag*/,
                                  void* /*ns*/) {
    return nullptr;
}

void* NativeBridgeGetExportedNamespace(const char* /*name*/) {
    return nullptr;
}

// ============================================================
// 3. heapprofd / profiling stubs
// ============================================================
// Heap profiling daemon client - not available on OH

bool AHeapProfileEnableCallbackRegister(void (*/*callback*/)(void*, const void*, bool)) {
    return false;
}

void AHeapProfile_reportAllocation(uint32_t /*heap_id*/, uint64_t /*id*/,
                                    uint64_t /*size*/) {}
void AHeapProfile_reportFree(uint32_t /*heap_id*/, uint64_t /*id*/) {}
uint32_t AHeapProfile_registerHeap(const char* /*heap_name*/) { return 0; }

// ============================================================
// 4. libarttools stubs
// ============================================================
// Process management utilities

int GetDex2OatPid() { return -1; }

// ============================================================
// 5. Metrics / reporting stubs
// ============================================================

void android_report_metric(const char* /*name*/, int64_t /*value*/) {}

// ============================================================
// 6. selinux stubs (ART uses these for file context)
// ============================================================
// OH has its own MAC (not SELinux), these are no-ops

int selinux_android_setcontext(unsigned int /*uid*/, bool /*isSystemServer*/,
                                const char* /*seInfo*/, const char* /*pkgname*/) {
    return 0;
}

int selinux_log_callback(int /*type*/, const char* /*fmt*/, ...) {
    return 0;
}

// ============================================================
// 7. tombstone / crash reporting stubs
// ============================================================

void engrave_tombstone_ucontext(int /*pid*/, int /*tid*/, int /*signal*/,
                                 int /*si_code*/, void* /*ucontext*/) {}

void tombstoned_connect(int /*pid*/, void** /*out*/, int* /*fd*/) {}

// ============================================================
// 8. meminfo stubs
// ============================================================

int android_mallopt(int /*opcode*/, void* /*arg*/, size_t /*arg_size*/) {
    return 0;
}

} // extern "C"
