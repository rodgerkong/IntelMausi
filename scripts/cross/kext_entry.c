/*
 * Minimal XNU kext entry metadata for cross-linking with ld64.lld on Linux.
 *
 * Apple's ld64 -kext normally synthesizes the kmod_info_t struct in
 * __DATA,__kmod and the __realmain/__antimain constructor iterators.
 * ld64.lld does not synthesize these yet, so we provide them explicitly
 * using the public <mach/kmod.h> ABI and ld64 section boundary symbols.
 */

#include <mach/kmod.h>
#include <libkern/OSTypes.h>

extern kern_return_t _start(kmod_info_t *ki, void *data);
extern kern_return_t _stop(kmod_info_t *ki, void *data);

typedef void (*kext_init_func_t)(void);

extern kext_init_func_t kext_init_start[]
    __asm("section$start$__DATA$__mod_init_func");
extern kext_init_func_t kext_init_end[]
    __asm("section$end$__DATA$__mod_init_func");
extern kext_init_func_t kext_term_start[]
    __asm("section$start$__DATA$__mod_term_func");
extern kext_init_func_t kext_term_end[]
    __asm("section$end$__DATA$__mod_term_func");

static void kext_noop_init(void) {}

__attribute__((used, section("__DATA,__mod_init_func")))
static kext_init_func_t kext_dummy_init = kext_noop_init;

__attribute__((used, section("__DATA,__mod_term_func")))
static kext_init_func_t kext_dummy_term = kext_noop_init;

__attribute__((used))
kern_return_t _realmain(kmod_info_t *ki, void *data)
{
    (void)ki;
    (void)data;
    for (kext_init_func_t *fn = kext_init_start; fn < kext_init_end; ++fn) {
        (*fn)();
    }
    return 0;
}

__attribute__((used))
kern_return_t _antimain(kmod_info_t *ki, void *data)
{
    (void)ki;
    (void)data;
    for (kext_init_func_t *fn = kext_term_start; fn < kext_term_end; ++fn) {
        (*fn)();
    }
    return 0;
}

__attribute__((used, section("__DATA,__kmod")))
kmod_info_t kmod_info = {
    .next = (kmod_info_t *)0,
    .info_version = 1,
    .id = 0,
    .name = "as.acidanthera.mieze.IntelMausi",
    .version = "1.0.9",
    .reference_count = 0,
    .reference_list = (kmod_reference_t *)0,
    .address = 0,
    .size = 0,
    .hdr_size = 0,
    .start = _start,
    .stop = _stop,
};

int _kext_apple_cc = 0;
