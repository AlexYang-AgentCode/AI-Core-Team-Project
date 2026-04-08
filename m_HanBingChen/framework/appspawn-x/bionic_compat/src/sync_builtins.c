// bionic_compat/src/sync_builtins.c
// Provides __sync_val_compare_and_swap_1 for ARM32.
// On ARM32, clang may emit calls to this GCC legacy builtin instead of
// inlining it. The clang builtins library only provides __atomic_* functions,
// not __sync_* legacy ones. This shim bridges the gap.
//
// We use -fno-builtin-__sync_val_compare_and_swap_1 to allow defining it,
// and use __asm__ label to ensure the correct symbol name in the output.

#include <stdint.h>

// Implementation using __atomic_compare_exchange_n (C11 atomic).
// Use __asm__ label to force the linker symbol name, bypassing clang's
// builtin redefinition check.
uint8_t __sync_val_cas_1_impl(volatile uint8_t* ptr,
                               uint8_t oldval,
                               uint8_t newval)
    __asm__("__sync_val_compare_and_swap_1");

uint8_t __sync_val_cas_1_impl(volatile uint8_t* ptr,
                               uint8_t oldval,
                               uint8_t newval) {
    uint8_t expected = oldval;
    __atomic_compare_exchange_n(ptr, &expected, newval, 0,
                                __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST);
    return expected;
}
