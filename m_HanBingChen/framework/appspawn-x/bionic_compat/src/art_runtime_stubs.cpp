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

// ============================================================
// 9. odrefresh / statsd stubs (Android-specific, not on OH)
// ============================================================
} // end extern "C"

#include <string>
namespace odrefresh {
bool UploadStatsIfAvailable(std::string* /*err*/) { return true; }
}

namespace art { namespace metrics {
void ReportDeviceMetrics() {}
}}

extern "C" {

// ============================================================
// 10. ARM quick entrypoint stubs (normally in assembly .S files)
// ============================================================
// ART quick entrypoints come from art_quick_entrypoints_arm.S which requires
// asm_support_gen.h (generated by full AOSP build). For cross-compilation,
// provide C trap stubs. Hidden symbols use hidden visibility; regular symbols
// use default visibility.
#define QUICK_STUB_HIDDEN(name) \
    __attribute__((visibility("hidden"))) void name() { __builtin_trap(); }
#define QUICK_STUB(name) \
    void name() { __builtin_trap(); }

// --- Hidden symbols (13, originally provided) ---
QUICK_STUB_HIDDEN(art_quick_proxy_invoke_handler)
QUICK_STUB_HIDDEN(art_quick_resolution_trampoline)
QUICK_STUB_HIDDEN(art_quick_generic_jni_trampoline)
QUICK_STUB_HIDDEN(art_quick_to_interpreter_bridge)
QUICK_STUB_HIDDEN(art_quick_imt_conflict_trampoline)
QUICK_STUB_HIDDEN(art_quick_deoptimize_from_compiled_code)
QUICK_STUB_HIDDEN(art_quick_method_entry_hook)
QUICK_STUB_HIDDEN(art_quick_method_exit_hook)
QUICK_STUB_HIDDEN(art_quick_compile_optimized)
QUICK_STUB_HIDDEN(art_quick_string_builder_append)
QUICK_STUB_HIDDEN(art_invoke_obsolete_method_stub)
QUICK_STUB_HIDDEN(art_jni_dlsym_lookup_stub)
QUICK_STUB_HIDDEN(art_jni_dlsym_lookup_critical_stub)

// --- Interpreter entrypoints ---
QUICK_STUB(ExecuteNterpImpl)
QUICK_STUB(ExecuteNterpWithClinitImpl)
QUICK_STUB(ExecuteSwitchImplAsm)
QUICK_STUB(artNterpAsmInstructionStart)
QUICK_STUB(artNterpAsmInstructionEnd)
QUICK_STUB(NterpGetInstanceFieldOffset)
QUICK_STUB(NterpGetMethod)
QUICK_STUB(NterpGetStaticField)
QUICK_STUB(GetArmInfo)
QUICK_STUB(artCheckForArmSdivInstruction)
QUICK_STUB(artCheckForArmv8AInstructions)

// --- JNI entrypoints ---
QUICK_STUB(art_jni_lock_object)
QUICK_STUB(art_jni_lock_object_no_inline)
QUICK_STUB(art_jni_unlock_object)
QUICK_STUB(art_jni_unlock_object_no_inline)
QUICK_STUB(art_jni_method_start)
QUICK_STUB(art_jni_method_end)
QUICK_STUB(art_jni_method_entry_hook)
QUICK_STUB(art_jni_monitored_method_start)
QUICK_STUB(art_jni_monitored_method_end)
QUICK_STUB(art_jni_read_barrier)

// --- Exception/control flow ---
QUICK_STUB(art_quick_deliver_exception)
QUICK_STUB(art_quick_do_long_jump)
QUICK_STUB(art_quick_test_suspend)
QUICK_STUB(art_quick_implicit_suspend)
QUICK_STUB(art_quick_osr_stub)
QUICK_STUB(art_quick_invoke_stub_internal)

// --- Throw entrypoints ---
QUICK_STUB(art_quick_throw_array_bounds)
QUICK_STUB(art_quick_throw_div_zero)
QUICK_STUB(art_quick_throw_null_pointer_exception)
QUICK_STUB(art_quick_throw_null_pointer_exception_from_signal)
QUICK_STUB(art_quick_throw_stack_overflow)
QUICK_STUB(art_quick_throw_string_bounds)

// --- Type/method resolution ---
QUICK_STUB(art_quick_check_instance_of)
QUICK_STUB(art_quick_initialize_static_storage)
QUICK_STUB(art_quick_resolve_string)
QUICK_STUB(art_quick_resolve_type)
QUICK_STUB(art_quick_resolve_type_and_verify_access)
QUICK_STUB(art_quick_resolve_method_handle)
QUICK_STUB(art_quick_resolve_method_type)
QUICK_STUB(art_quick_invoke_custom)
QUICK_STUB(art_quick_invoke_polymorphic)

// --- Lock ---
QUICK_STUB(art_quick_lock_object)
QUICK_STUB(art_quick_lock_object_no_inline)
QUICK_STUB(art_quick_unlock_object)
QUICK_STUB(art_quick_unlock_object_no_inline)

// --- Invoke trampolines ---
QUICK_STUB(art_quick_invoke_direct_trampoline_with_access_check)
QUICK_STUB(art_quick_invoke_interface_trampoline_with_access_check)
QUICK_STUB(art_quick_invoke_static_trampoline_with_access_check)
QUICK_STUB(art_quick_invoke_super_trampoline_with_access_check)
QUICK_STUB(art_quick_invoke_virtual_trampoline_with_access_check)

// --- Field get/set ---
QUICK_STUB(art_quick_get_boolean_instance) QUICK_STUB(art_quick_get_boolean_static)
QUICK_STUB(art_quick_get_byte_instance) QUICK_STUB(art_quick_get_byte_static)
QUICK_STUB(art_quick_get_char_instance) QUICK_STUB(art_quick_get_char_static)
QUICK_STUB(art_quick_get_short_instance) QUICK_STUB(art_quick_get_short_static)
QUICK_STUB(art_quick_get32_instance) QUICK_STUB(art_quick_get32_static)
QUICK_STUB(art_quick_get64_instance) QUICK_STUB(art_quick_get64_static)
QUICK_STUB(art_quick_get_obj_instance) QUICK_STUB(art_quick_get_obj_static)
QUICK_STUB(art_quick_set8_instance) QUICK_STUB(art_quick_set8_static)
QUICK_STUB(art_quick_set16_instance) QUICK_STUB(art_quick_set16_static)
QUICK_STUB(art_quick_set32_instance) QUICK_STUB(art_quick_set32_static)
QUICK_STUB(art_quick_set64_instance) QUICK_STUB(art_quick_set64_static)
QUICK_STUB(art_quick_set_obj_instance) QUICK_STUB(art_quick_set_obj_static)

// --- Misc ---
QUICK_STUB(art_quick_aput_obj)
QUICK_STUB(art_quick_indexof)
QUICK_STUB(art_quick_update_inline_cache)
QUICK_STUB(art_quick_read_barrier_mark_reg00)
QUICK_STUB(art_quick_read_barrier_mark_reg01)
QUICK_STUB(art_quick_read_barrier_mark_reg02)
QUICK_STUB(art_quick_read_barrier_mark_reg03)
QUICK_STUB(art_quick_read_barrier_mark_reg04)
QUICK_STUB(art_quick_read_barrier_mark_reg05)
QUICK_STUB(art_quick_read_barrier_mark_reg06)
QUICK_STUB(art_quick_read_barrier_mark_reg07)
QUICK_STUB(art_quick_read_barrier_mark_reg08)
QUICK_STUB(art_quick_read_barrier_mark_reg09)
QUICK_STUB(art_quick_read_barrier_mark_reg10)
QUICK_STUB(art_quick_read_barrier_mark_reg11)

// --- Math ---
QUICK_STUB(art_quick_d2l) QUICK_STUB(art_quick_f2l)
QUICK_STUB(art_quick_l2f) QUICK_STUB(art_quick_mul_long)
QUICK_STUB(art_quick_shl_long) QUICK_STUB(art_quick_shr_long)
QUICK_STUB(art_quick_ushr_long) QUICK_STUB(art_quick_fmod)
QUICK_STUB(art_quick_fmodf)

// --- Allocator entrypoints (6 allocators × object/array/string variants × instrumented) ---
#define ALLOC_STUBS(allocator) \
    QUICK_STUB(art_quick_alloc_object_resolved_ ## allocator) \
    QUICK_STUB(art_quick_alloc_object_resolved_ ## allocator ## _instrumented) \
    QUICK_STUB(art_quick_alloc_object_initialized_ ## allocator) \
    QUICK_STUB(art_quick_alloc_object_initialized_ ## allocator ## _instrumented) \
    QUICK_STUB(art_quick_alloc_object_with_checks_ ## allocator) \
    QUICK_STUB(art_quick_alloc_object_with_checks_ ## allocator ## _instrumented) \
    QUICK_STUB(art_quick_alloc_array_resolved_ ## allocator) \
    QUICK_STUB(art_quick_alloc_array_resolved_ ## allocator ## _instrumented) \
    QUICK_STUB(art_quick_alloc_array_resolved8_ ## allocator) \
    QUICK_STUB(art_quick_alloc_array_resolved8_ ## allocator ## _instrumented) \
    QUICK_STUB(art_quick_alloc_array_resolved16_ ## allocator) \
    QUICK_STUB(art_quick_alloc_array_resolved16_ ## allocator ## _instrumented) \
    QUICK_STUB(art_quick_alloc_array_resolved32_ ## allocator) \
    QUICK_STUB(art_quick_alloc_array_resolved32_ ## allocator ## _instrumented) \
    QUICK_STUB(art_quick_alloc_array_resolved64_ ## allocator) \
    QUICK_STUB(art_quick_alloc_array_resolved64_ ## allocator ## _instrumented) \
    QUICK_STUB(art_quick_alloc_string_object_ ## allocator) \
    QUICK_STUB(art_quick_alloc_string_object_ ## allocator ## _instrumented) \
    QUICK_STUB(art_quick_alloc_string_from_bytes_ ## allocator) \
    QUICK_STUB(art_quick_alloc_string_from_bytes_ ## allocator ## _instrumented) \
    QUICK_STUB(art_quick_alloc_string_from_chars_ ## allocator) \
    QUICK_STUB(art_quick_alloc_string_from_chars_ ## allocator ## _instrumented) \
    QUICK_STUB(art_quick_alloc_string_from_string_ ## allocator) \
    QUICK_STUB(art_quick_alloc_string_from_string_ ## allocator ## _instrumented)

ALLOC_STUBS(dlmalloc)
ALLOC_STUBS(rosalloc)
ALLOC_STUBS(bump_pointer)
ALLOC_STUBS(tlab)
ALLOC_STUBS(region)
ALLOC_STUBS(region_tlab)

#undef ALLOC_STUBS
#undef QUICK_STUB
#undef QUICK_STUB_HIDDEN

// ============================================================
// 11. Truly unresolved ART symbols (73) — from excluded files
//     and libartbase/libdexfile symbols not in cross-compiled versions.
//     These are C++-mangled names, provided as extern "C" trap stubs
//     to satisfy RTLD_NOW loading.
// ============================================================
#define TRAP_STUB(mangled) void mangled() { __builtin_trap(); }

// --- ProfileCompilationInfo (profile/JIT, not needed for interpreter mode) ---
TRAP_STUB(_ZN3art22ProfileCompilationInfo10AddMethodsERKNSt3__h6vectorINS_17ProfileMethodInfoENS1_9allocatorIS3_EEEENS0_13MethodHotness4FlagERKNS0_23ProfileSampleAnnotationE)
TRAP_STUB(_ZN3art22ProfileCompilationInfo11DexFileData9AddMethodENS0_13MethodHotness4FlagEj)
TRAP_STUB(_ZN3art22ProfileCompilationInfo19GetOrAddDexFileDataERKNSt3__h12basic_stringIcNS1_11char_traitsIcEENS1_9allocatorIcEEEEjjj)
TRAP_STUB(_ZN3art22ProfileCompilationInfo21FindOrCreateTypeIndexERKNS_7DexFileEPKc)
TRAP_STUB(_ZN3art22ProfileCompilationInfo24GetProfileDexFileBaseKeyERKNSt3__h12basic_stringIcNS1_11char_traitsIcEENS1_9allocatorIcEEEE)
TRAP_STUB(_ZN3art22ProfileCompilationInfo24ProfileFilterFnAcceptAllERKNSt3__h12basic_stringIcNS1_11char_traitsIcEENS1_9allocatorIcEEEEj)
TRAP_STUB(_ZN3art22ProfileCompilationInfo29GetProfileDexFileAugmentedKeyERKNSt3__h12basic_stringIcNS1_11char_traitsIcEENS1_9allocatorIcEEEERKNS0_23ProfileSampleAnnotationE)
TRAP_STUB(_ZN3art22ProfileCompilationInfo4LoadEibRKNSt3__h8functionIFbRKNS1_12basic_stringIcNS1_11char_traitsIcEENS1_9allocatorIcEEEEjEEE)
TRAP_STUB(_ZN3art22ProfileCompilationInfo4LoadERKNSt3__h12basic_stringIcNS1_11char_traitsIcEENS1_9allocatorIcEEEEb)
TRAP_STUB(_ZN3art22ProfileCompilationInfo4SaveERKNSt3__h12basic_stringIcNS1_11char_traitsIcEENS1_9allocatorIcEEEEPy)
TRAP_STUB(_ZN3art22ProfileCompilationInfo9ClearDataEv)
TRAP_STUB(_ZN3art22ProfileCompilationInfo9MergeWithERKS0_b)
TRAP_STUB(_ZN3art22ProfileCompilationInfoC1Eb)
TRAP_STUB(_ZN3art22ProfileCompilationInfoC1EPNS_9ArenaPoolEb)
TRAP_STUB(_ZN3art22ProfileCompilationInfoD1Ev)
TRAP_STUB(_ZN3art15ProfileBootInfo4LoadEiRKNSt3__h6vectorIPKNS_7DexFileENS1_9allocatorIS5_EEEE)

// --- InstructionSetFeatures (non-ARM32 architectures, never called on ARM32) ---
TRAP_STUB(_ZN3art25X86InstructionSetFeatures10FromBitmapEjb)
TRAP_STUB(_ZN3art25X86InstructionSetFeatures11FromVariantERKNSt3__h12basic_stringIcNS1_11char_traitsIcEENS1_9allocatorIcEEEEPS7_b)
TRAP_STUB(_ZN3art27Arm64InstructionSetFeatures10FromBitmapEj)
TRAP_STUB(_ZN3art27Arm64InstructionSetFeatures11FromVariantERKNSt3__h12basic_stringIcNS1_11char_traitsIcEENS1_9allocatorIcEEEEPS7_)
TRAP_STUB(_ZN3art29Riscv64InstructionSetFeatures10FromBitmapEj)
TRAP_STUB(_ZN3art29Riscv64InstructionSetFeatures11FromVariantERKNSt3__h12basic_stringIcNS1_11char_traitsIcEENS1_9allocatorIcEEEEPS7_)
TRAP_STUB(_ZN3art23GetInstructionSetStringENS_14InstructionSetE)
TRAP_STUB(_ZN3art27GetInstructionSetFromStringEPKc)
TRAP_STUB(_ZN3art27GetSupportedInstructionSetsEPNSt3__h12basic_stringIcNS0_11char_traitsIcEENS0_9allocatorIcEEEE)
TRAP_STUB(_ZN3art19InstructionSetAbortENS_14InstructionSetE)

// --- MarkCompact GC (excluded, uses UFFD not available on ARM32) ---
TRAP_STUB(_ZN3art2gc9collector11MarkCompact13SigbusHandlerEP9siginfo_t)
TRAP_STUB(_ZN3art2gc9collector11MarkCompact20GetUffdAndMinorFaultEv)
TRAP_STUB(_ZN3art2gc9collector11MarkCompactC1EPNS0_4HeapE)

// --- Metrics/statsd (excluded, Android-specific) ---
TRAP_STUB(_ZN3art7metrics10ArtMetrics14DumpForSigQuitERNSt3__h13basic_ostreamIcNS2_11char_traitsIcEEEE)
TRAP_STUB(_ZN3art7metrics10ArtMetrics36ReportAllMetricsAndResetValueMetricsERKNSt3__h6vectorIPNS0_14MetricsBackendENS2_9allocatorIS5_EEEE)
TRAP_STUB(_ZN3art7metrics10ArtMetrics5ResetEv)
TRAP_STUB(_ZN3art7metrics10ArtMetricsC1Ev)
TRAP_STUB(_ZN3art7metrics10LogBackendC1ENSt3__h10unique_ptrINS0_16MetricsFormatterENS2_14default_deleteIS4_EEEEN7android4base11LogSeverityE)
TRAP_STUB(_ZN3art7metrics11FileBackendC1ENSt3__h10unique_ptrINS0_16MetricsFormatterENS2_14default_deleteIS4_EEEERKNS2_12basic_stringIcNS2_11char_traitsIcEENS2_9allocatorIcEEEE)
TRAP_STUB(_ZN3art7metrics11SessionData13CreateDefaultEv)

// --- Misc utility ---
TRAP_STUB(_ZN3art12XzDecompressENS_8ArrayRefIKhEEPNSt3__h6vectorIhNS3_9allocatorIhEEEE)

// --- operator<< (debug printing, never critical path) ---
TRAP_STUB(_ZN3art15instrumentationlsERNSt3__h13basic_ostreamIcNS1_11char_traitsIcEEEENS0_15Instrumentation20InstrumentationLevelE)
TRAP_STUB(_ZN3art2gc5spacelsERNSt3__h13basic_ostreamIcNS2_11char_traitsIcEEEENS1_11RegionSpace10RegionTypeE)
TRAP_STUB(_ZN3art2gc5spacelsERNSt3__h13basic_ostreamIcNS2_11char_traitsIcEEEENS1_11RegionSpace11RegionStateE)
TRAP_STUB(_ZN3art2gc5spacelsERNSt3__h13basic_ostreamIcNS2_11char_traitsIcEEEENS1_17GcRetentionPolicyE)
TRAP_STUB(_ZN3art2gc5spacelsERNSt3__h13basic_ostreamIcNS2_11char_traitsIcEEEENS1_9SpaceTypeE)
TRAP_STUB(_ZN3art2gc9allocatorlsERNSt3__h13basic_ostreamIcNS2_11char_traitsIcEEEENS1_8RosAlloc11PageMapKindE)
TRAP_STUB(_ZN3art2gc9collectorlsERNSt3__h13basic_ostreamIcNS2_11char_traitsIcEEEENS1_6GcTypeE)
TRAP_STUB(_ZN3art2gclsERNSt3__h13basic_ostreamIcNS1_11char_traitsIcEEEENS0_13AllocatorTypeE)
TRAP_STUB(_ZN3art2gclsERNSt3__h13basic_ostreamIcNS1_11char_traitsIcEEEENS0_13CollectorTypeE)
TRAP_STUB(_ZN3art2gclsERNSt3__h13basic_ostreamIcNS1_11char_traitsIcEEEENS0_13WeakRootStateE)
TRAP_STUB(_ZN3art8verifierlsERNSt3__h13basic_ostreamIcNS1_11char_traitsIcEEEENS0_10MethodTypeE)
TRAP_STUB(_ZN3art8verifierlsERNSt3__h13basic_ostreamIcNS1_11char_traitsIcEEEENS0_11FailureKindE)
TRAP_STUB(_ZN3art8verifierlsERNSt3__h13basic_ostreamIcNS1_11char_traitsIcEEEENS0_11VerifyErrorE)
TRAP_STUB(_ZN3artlsERNSt3__h13basic_ostreamIcNS0_11char_traitsIcEEEENS_10InvokeTypeE)
TRAP_STUB(_ZN3artlsERNSt3__h13basic_ostreamIcNS0_11char_traitsIcEEEENS_11ClassStatusE)
TRAP_STUB(_ZN3artlsERNSt3__h13basic_ostreamIcNS0_11char_traitsIcEEEENS_11ImageHeader11ImageMethodE)
TRAP_STUB(_ZN3artlsERNSt3__h13basic_ostreamIcNS0_11char_traitsIcEEEENS_11ImageHeader11StorageModeE)
TRAP_STUB(_ZN3artlsERNSt3__h13basic_ostreamIcNS0_11char_traitsIcEEEENS_11ImageHeader13ImageSectionsE)
TRAP_STUB(_ZN3artlsERNSt3__h13basic_ostreamIcNS0_11char_traitsIcEEEENS_11Instruction6FormatE)
TRAP_STUB(_ZN3artlsERNSt3__h13basic_ostreamIcNS0_11char_traitsIcEEEENS_11ThreadStateE)
TRAP_STUB(_ZN3artlsERNSt3__h13basic_ostreamIcNS0_11char_traitsIcEEEENS_12JdwpProviderE)
TRAP_STUB(_ZN3artlsERNSt3__h13basic_ostreamIcNS0_11char_traitsIcEEEENS_12OatClassTypeE)
TRAP_STUB(_ZN3artlsERNSt3__h13basic_ostreamIcNS0_11char_traitsIcEEEENS_13SuspendReasonE)
TRAP_STUB(_ZN3artlsERNSt3__h13basic_ostreamIcNS0_11char_traitsIcEEEENS_14InstructionSetE)
TRAP_STUB(_ZN3artlsERNSt3__h13basic_ostreamIcNS0_11char_traitsIcEEEENS_15CompilationKindE)
TRAP_STUB(_ZN3artlsERNSt3__h13basic_ostreamIcNS0_11char_traitsIcEEEENS_15IndirectRefKindE)
TRAP_STUB(_ZN3artlsERNSt3__h13basic_ostreamIcNS0_11char_traitsIcEEEENS_15LinearAllocKindE)
TRAP_STUB(_ZN3artlsERNSt3__h13basic_ostreamIcNS0_11char_traitsIcEEEENS_20ReflectionSourceTypeE)
TRAP_STUB(_ZN3artlsERNSt3__h13basic_ostreamIcNS0_11char_traitsIcEEEENS_25EncodedArrayValueIterator9ValueTypeE)
TRAP_STUB(_ZN3artlsERNSt3__h13basic_ostreamIcNS0_11char_traitsIcEEEENS_8LockWord9LockStateE)
TRAP_STUB(_ZN3artlsERNSt3__h13basic_ostreamIcNS0_11char_traitsIcEEEENS_8RootTypeE)
TRAP_STUB(_ZN3artlsERNSt3__h13basic_ostreamIcNS0_11char_traitsIcEEEENS_8StubTypeE)
TRAP_STUB(_ZN3artlsERNSt3__h13basic_ostreamIcNS0_11char_traitsIcEEEENS_8VRegKindE)
TRAP_STUB(_ZN3artlsERNSt3__h13basic_ostreamIcNS0_11char_traitsIcEEEENS_9JniIdTypeE)
TRAP_STUB(_ZN3artlsERNSt3__h13basic_ostreamIcNS0_11char_traitsIcEEEENS_9LockLevelE)

// --- Static data member (not a function, needs storage) ---
// ProfileSampleAnnotation::kNone is a static const object
char _ZN3art22ProfileCompilationInfo23ProfileSampleAnnotation5kNoneE[64] = {0};

#undef TRAP_STUB

} // extern "C"
