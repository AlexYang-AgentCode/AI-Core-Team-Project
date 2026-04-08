// bionic_compat/include/libcxx_compat.h
// C++ standard library compatibility: bionic libcxx -> OH musl libcxx-ohos
//
// OH's musl-based libcxx-ohos has subtle differences from bionic's libcxx.
// This header is force-included (-include) in all cross-compiled AOSP C++ files.
//
// IMPORTANT: This header must NOT include any C++ stdlib headers (<type_traits>,
// <cmath>, etc.) because:
//   1. Layer 1 (bionic_compat) is compiled with -nostdinc++
//   2. The musl sysroot's stddef.h doesn't define nullptr_t, causing cascade
//      failures in libcxx-ohos headers
// Instead, use compiler builtins and minimal definitions.
#ifndef BIONIC_COMPAT_LIBCXX_COMPAT_H
#define BIONIC_COMPAT_LIBCXX_COMPAT_H

// ============================================================
// 0. nullptr_t definition (missing from musl's stddef.h)
// ============================================================
// libcxx-ohos headers (type_traits, string, etc.) do `using ::nullptr_t`
// which requires nullptr_t in the global namespace. Musl's stddef.h doesn't
// provide it, but clang's builtin stddef.h does. Define it here before any
// C++ stdlib header is included.
#if defined(__cplusplus) && !defined(_NULLPTR_T_DEFINED)
#define _NULLPTR_T_DEFINED
namespace std { typedef decltype(nullptr) nullptr_t; }
using ::std::nullptr_t;
#endif

// ============================================================
// 1. __promote template (missing from musl's <cmath>)
// ============================================================
// AOSP code uses std::__promote<> for numeric type promotion in math functions.
// Provide it using only compiler builtins, no <type_traits> needed.
#if defined(__cplusplus) && !defined(__BIONIC__) && !defined(_LIBCPP_PROMOTE_H)
namespace std {

template <class _Tp, bool _IsInt = ((_Tp)1.5 == (_Tp)1)>  // integer check
struct __promote_impl { typedef double type; };  // integers promote to double

template <class _Tp>
struct __promote_impl<_Tp, false> {};  // non-integer, non-float: no type

template <> struct __promote_impl<float, false> { typedef float type; };
template <> struct __promote_impl<double, false> { typedef double type; };
template <> struct __promote_impl<long double, false> { typedef long double type; };

template <class _A1, class _A2 = void, class _A3 = void>
struct __promote {
    typedef decltype(
        typename __promote_impl<_A1>::type() +
        typename __promote_impl<_A2>::type() +
        typename __promote_impl<_A3>::type()
    ) type;
};

template <class _A1>
struct __promote<_A1, void, void> {
    typedef typename __promote_impl<_A1>::type type;
};

template <class _A1, class _A2>
struct __promote<_A1, _A2, void> {
    typedef decltype(
        typename __promote_impl<_A1>::type() +
        typename __promote_impl<_A2>::type()
    ) type;
};

} // namespace std
#endif // __cplusplus && !__BIONIC__ && !_LIBCPP_PROMOTE_H

// ============================================================
// 2. Math function compatibility
// ============================================================
// NOTE: Do NOT define isnan/isinf/signbit/isfinite/isnormal as macros here.
// VIXL and other code use std::isnan() as a function call, and macro
// definitions would expand inside the qualified name causing
// "expected unqualified-id" errors.
// The musl <math.h> and libcxx-ohos <cmath> already provide these correctly.

// ============================================================
// 3. Missing Bionic-specific macros/defines
// ============================================================

// __ANDROID_API__ - ART uses this for API-level gating
#ifndef __ANDROID_API__
#define __ANDROID_API__ 34
#endif

// __ANDROID_UNAVAILABLE_SYMBOLS_ARE_WEAK__
#ifndef __ANDROID_UNAVAILABLE_SYMBOLS_ARE_WEAK__
#define __ANDROID_UNAVAILABLE_SYMBOLS_ARE_WEAK__ 0
#endif

// PAGE_SIZE
#ifndef PAGE_SIZE
#define PAGE_SIZE 4096
#endif

// MAX_TASK_COMM_LEN - used by ART thread naming
#ifndef MAX_TASK_COMM_LEN
#define MAX_TASK_COMM_LEN 16
#endif

// ============================================================
// 4. userfaultfd compatibility
// ============================================================
#ifndef __NR_userfaultfd
#if defined(__aarch64__)
#define __NR_userfaultfd 282
#elif defined(__x86_64__)
#define __NR_userfaultfd 323
#endif
#endif

// ============================================================
// 5. TLS slot for ART thread self pointer
// ============================================================
#ifndef TLS_SLOT_ART_THREAD_SELF
#define TLS_SLOT_ART_THREAD_SELF 7
#endif

// ============================================================
// 6. android/log.h priority levels
// ============================================================
// NOTE: Do NOT define ANDROID_LOG_* here as macros.
// android/log.h defines them as enum values, and macro definitions
// would conflict with the enum (causing "expected identifier" errors).
// The enum values are provided by the AOSP log headers themselves.

// ============================================================
// 7. Suppress common cross-compilation warnings
// ============================================================
#if defined(__clang__)
#pragma clang diagnostic ignored "-Wc99-designator"
#pragma clang diagnostic ignored "-Wunused-private-field"
#pragma clang diagnostic ignored "-Wmissing-field-initializers"
#pragma clang diagnostic ignored "-Wgnu-designator"
#pragma clang diagnostic ignored "-Wextern-c-compat"
#endif


// ============================================================
// 9. Fix cstdlib abs() conflict (musl vs libc++)
// ============================================================
// musl stdlib.h declares abs(int), and OH libc++ cstdlib does "using ::abs"
// which conflicts. Pre-include cstdlib to let libc++ claim it first.
// NOTE: Do NOT pre-include <cstdlib> or <cmath> here.
// It causes cascade failures in ART headers (conflicts with art/runtime definitions).
// The abs() conflict between musl and libc++ is handled by -Wno-error=header-hygiene.

#endif // BIONIC_COMPAT_LIBCXX_COMPAT_H

// ============================================================
// 8. ARM32: Suppress std::atomic lock-free static_asserts
// ============================================================
// On ARM32, std::atomic<uint64_t> is not lock-free (requires libatomic).
// ART assumes 64-bit atomics are always lock-free (true on arm64/x86_64).
// Instead of a macro (which breaks libc++ <atomic> header), we redefine
// static_assert to be a no-op when the condition involves is_always_lock_free.
// This is applied via -DART_ARM32_ATOMIC_WORKAROUND in the build script,
// and the actual static_asserts are patched in thread.h and metrics.h.


// ============================================================
// 10. Bionic-specific function stubs
// ============================================================
#ifdef __cplusplus
extern "C" {
#endif
#ifndef __BIONIC__
static inline void setprogname(const char* name) { (void)name; }
#endif
#ifdef __cplusplus
}
#endif


// ============================================================
// 11. ARM cacheflush() - Linux ARM specific syscall
// ============================================================
#if defined(__arm__) && !defined(__BIONIC__)
#include <unistd.h>
#include <sys/syscall.h>
static inline int cacheflush(long start, long end, long flags) {
    return syscall(__ARM_NR_cacheflush, start, end, flags);
}
#endif


// ============================================================
// 12. ART address space defines
// ============================================================
#ifndef ART_BASE_ADDRESS_MIN_DELTA
#define ART_BASE_ADDRESS_MIN_DELTA (-0x1000000)
#define ART_BASE_ADDRESS_MAX_DELTA 0x1000000
#endif


// ============================================================
// 13. Sigchain stubs
// ============================================================
#ifdef __cplusplus
extern "C" {
#endif
#if !defined(__BIONIC__) && __has_include(<signal.h>)
// sigchain EnsureFrontOfChain is normally in bionic
#include <signal.h>
struct SigchainAction {
    bool (*sc_sigaction)(int, siginfo_t*, void*);
    bool sa_flags;
};
void EnsureFrontOfChain(int signo, const SigchainAction* action) __attribute__((weak));
#endif // !__BIONIC__ && signal.h
#ifdef __cplusplus
}
#endif


// ============================================================
// 14. userfaultfd defines for ARM32
// ============================================================
#ifndef UFFD_USER_MODE_ONLY
#define UFFD_USER_MODE_ONLY 1
#endif
#ifndef UFFD_FEATURE_MINOR_SHMEM
#define UFFD_FEATURE_MINOR_SHMEM (1 << 10)
#endif

