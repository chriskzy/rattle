/* SPDX-License-Identifier: Apache-2.0 */
/* Native Darwin fixture for the typed FileBacked boundary. Not a Rattle
   emitter or MIR proof. The frozen, unnamed backing is constructed here. */
#define _DARWIN_C_SOURCE
#include <sys/mman.h>
#include <sys/stat.h>
#include <mach/mach.h>
#include <mach/mach_vm.h>
#include <stdint.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <fcntl.h>
#include <unistd.h>
#include <limits.h>
#include <stdbool.h>

typedef struct {
    int fd;
    dev_t device;
    ino_t inode;
    uint64_t generation;
    off_t extent;
} FrozenTicket;

typedef struct {
    int fd;
    dev_t device;
    ino_t inode;
    uint64_t backing_generation;
    off_t offset;
    size_t length;
} Request;

typedef struct {
    const uint8_t *base;
    size_t logical_length, rounded_length;
    uint64_t map_generation, loan_generation;
    unsigned releases;
    bool lent;
    size_t loan_offset, loan_length;
} State;

typedef struct { uint64_t map_generation, loan_generation; } LoanKey;

static bool map_frozen(State *s, FrozenTicket t, Request r,
                       size_t page, bool simulate_refusal) {
    struct stat st;
    if (simulate_refusal || s->base || s->map_generation == UINT64_MAX ||
        r.fd != t.fd || r.device != t.device || r.inode != t.inode ||
        r.backing_generation != t.generation || r.offset < 0 ||
        page != 16384 || (uintmax_t)r.offset % page != 0 || r.length == 0 ||
        t.extent < r.offset || r.length > (uintmax_t)(t.extent - r.offset) ||
        r.length > SIZE_MAX - (page - 1))
        return false;
    if (fstat(t.fd, &st) || !S_ISREG(st.st_mode) || st.st_nlink != 0 ||
        st.st_dev != t.device || st.st_ino != t.inode || st.st_size != t.extent)
        return false;
    int flags = fcntl(t.fd, F_GETFL);
    if (flags < 0 || (flags & O_ACCMODE) != O_RDONLY) return false;
    size_t rounded = (r.length + page - 1) / page * page;
    void *base = mmap(NULL, r.length, PROT_READ, MAP_PRIVATE, t.fd, r.offset);
    if (base == MAP_FAILED) return false;
    uintptr_t addr = (uintptr_t)base;
    const uint64_t limit = (UINT64_C(1) << 47) - page;
    if (addr < (UINT64_C(1) << 32) || addr % page || addr > limit || rounded > limit - addr) {
        (void)munmap(base, rounded);
        return false;
    }
    s->base = base;
    s->logical_length = r.length;
    s->rounded_length = rounded;
    ++s->map_generation;
    return true;
}

static bool acquire(State *s, uint64_t token, size_t off, size_t len, LoanKey *key) {
    if (!s->base || s->lent || token != s->map_generation ||
        s->loan_generation == UINT64_MAX || len == 0 ||
        off > s->logical_length || len > s->logical_length - off || !key)
        return false;
    s->lent = true;
    s->loan_offset = off;
    s->loan_length = len;
    ++s->loan_generation;
    *key = (LoanKey){s->map_generation, s->loan_generation};
    return true;
}

static bool correct_loan(const State *s, LoanKey key) {
    return s->lent && s->base && key.map_generation == s->map_generation &&
           key.loan_generation == s->loan_generation;
}

static bool read_byte(const State *s, LoanKey key, size_t i, uint8_t *result) {
    if (!correct_loan(s, key) || i >= s->loan_length || !result) return false;
    *result = s->base[s->loan_offset + i];
    return true;
}

static bool retire_loan(State *s, LoanKey key) {
    if (!correct_loan(s, key)) return false;
    s->lent = false;
    s->loan_offset = s->loan_length = 0;
    return true;
}

static bool retire_map(State *s, uint64_t token, bool simulate_refusal) {
    if (simulate_refusal || !s->base || s->lent || token != s->map_generation ||
        s->releases == UINT_MAX)
        return false;
    if (munmap((void *)s->base, s->rounded_length)) return false;
    s->base = NULL;
    s->logical_length = s->rounded_length = 0;
    ++s->releases;
    return true;
}

static bool region_info(uintptr_t addr, mach_vm_address_t *region,
                        mach_vm_size_t *length, vm_prot_t *prot) {
    *region = addr;
    vm_region_basic_info_data_64_t info;
    mach_msg_type_number_t count = VM_REGION_BASIC_INFO_COUNT_64;
    mach_port_t object = MACH_PORT_NULL;
    kern_return_t kr = mach_vm_region(mach_task_self(), region, length,
        VM_REGION_BASIC_INFO_64, (vm_region_info_t)&info, &count, &object);
    if (object != MACH_PORT_NULL) mach_port_deallocate(mach_task_self(), object);
    if (kr != KERN_SUCCESS) return false;
    *prot = info.protection;
    return true;
}

static bool actual_read_only(const State *s) {
    mach_vm_address_t region;
    mach_vm_size_t length;
    vm_prot_t prot;
    uintptr_t base = (uintptr_t)s->base;
    if (!region_info(base, &region, &length, &prot) || region > base ||
        base - region > length || s->rounded_length > length - (base - region))
        return false;
    return (prot & VM_PROT_READ) && !(prot & (VM_PROT_WRITE | VM_PROT_EXECUTE));
}

static bool no_live_region(uintptr_t base) {
    mach_vm_address_t region;
    mach_vm_size_t length;
    vm_prot_t prot;
    return !region_info(base, &region, &length, &prot) || region > base ||
           base - region >= length || prot == VM_PROT_NONE;
}

#define REQUIRE(x) do { if (!(x)) { fprintf(stderr,"FAIL line %d\n",__LINE__); return 1; } } while (0)

int main(void) {
    const long page = sysconf(_SC_PAGESIZE);
    REQUIRE(page == 16384);
    char name[] = "/tmp/rattled-frozen-lifecycle.XXXXXX";
    int writer = mkstemp(name);
    REQUIRE(writer >= 0);
    uint8_t source[128];
    for (size_t i = 0; i < sizeof source; ++i) source[i] = (uint8_t)(17 + i);
    REQUIRE(pwrite(writer, source, sizeof source, page) == (ssize_t)sizeof source);
    int reader = open(name, O_RDONLY);
    REQUIRE(reader >= 0 && unlink(name) == 0 && close(writer) == 0);
    /* The fixture owns creation, closes its sole writer, and unlinks the
       private name. A real external file does not gain this property just
       by passing fstat or MAP_PRIVATE. */
    struct stat st;
    REQUIRE(fstat(reader, &st) == 0 && st.st_nlink == 0);
    FrozenTicket ticket = {reader, st.st_dev, st.st_ino, 4, st.st_size};
    Request req = {reader, st.st_dev, st.st_ino, 4, page, sizeof source};
    State s = {0};
    Request bad = req; bad.backing_generation = 3;
    REQUIRE(!map_frozen(&s, ticket, bad, (size_t)page, false));
    bad = req; bad.inode++;
    REQUIRE(!map_frozen(&s, ticket, bad, (size_t)page, false));
    bad = req; bad.fd++;
    REQUIRE(!map_frozen(&s, ticket, bad, (size_t)page, false));
    bad = req; bad.offset++;
    REQUIRE(!map_frozen(&s, ticket, bad, (size_t)page, false));
    bad = req; bad.length++;
    REQUIRE(!map_frozen(&s, ticket, bad, (size_t)page, false));
    bad = req; bad.length = 0;
    REQUIRE(!map_frozen(&s, ticket, bad, (size_t)page, false));
    REQUIRE(!map_frozen(&s, ticket, req, (size_t)page, true) && !s.base && !s.map_generation);
    REQUIRE(map_frozen(&s, ticket, req, (size_t)page, false));
    REQUIRE(s.map_generation == 1 && s.logical_length == 128 && s.rounded_length == 16384);
    REQUIRE(actual_read_only(&s));
    REQUIRE(!map_frozen(&s, ticket, req, (size_t)page, false) && s.map_generation == 1);

    unsigned trials = 0, accepted = 0;
    for (uint64_t token = 0; token < 3; ++token)
        for (size_t off = 0; off <= 130; ++off)
            for (size_t len = 0; len <= 130; ++len) {
                LoanKey key = {99, 99};
                const uint64_t previous = s.loan_generation;
                const bool want = token == 1 && len > 0 && off <= sizeof source && len <= sizeof source - off;
                REQUIRE(acquire(&s, token, off, len, &key) == want);
                uint8_t data = 0xCC;
                if (want) {
                    REQUIRE(key.map_generation == 1 && key.loan_generation == previous + 1);
                    REQUIRE(!retire_map(&s, token, false) && s.lent && s.base);
                    LoanKey unused = {0, 0};
                    REQUIRE(!acquire(&s, token, 0, 1, &unused));
                    REQUIRE(read_byte(&s, key, 0, &data) && data == source[off]);
                    REQUIRE(read_byte(&s, key, len - 1, &data) && data == source[off + len - 1]);
                    REQUIRE(!read_byte(&s, key, len, &data));
                    REQUIRE(!retire_loan(&s, (LoanKey){1, previous}));
                    REQUIRE(retire_loan(&s, key) && !s.lent);
                    REQUIRE(!retire_loan(&s, key) && !read_byte(&s, key, 0, &data));
                    ++accepted;
                } else {
                    REQUIRE(key.map_generation == 99 && key.loan_generation == 99);
                    REQUIRE(s.loan_generation == previous && !s.lent);
                }
                ++trials;
            }
    uintptr_t first = (uintptr_t)s.base;
    REQUIRE(!retire_map(&s, 1, true) && s.base && s.releases == 0);
    REQUIRE(retire_map(&s, 1, false) && !s.base && s.releases == 1);
    REQUIRE(no_live_region(first));
    REQUIRE(!retire_map(&s, 1, false) && s.releases == 1);
    REQUIRE(map_frozen(&s, ticket, req, (size_t)page, false) && s.map_generation == 2);
    REQUIRE(actual_read_only(&s));
    LoanKey key;
    REQUIRE(!acquire(&s, 1, 0, 1, &key));
    REQUIRE(!retire_map(&s, 1, false));
    /* The remaining read descriptor may now close; the VM mapping retains the
       backing. Identity is not re-established from this fd after closure. */
    REQUIRE(close(reader) == 0);
    REQUIRE(acquire(&s, 2, 127, 1, &key));
    uint8_t data;
    REQUIRE(read_byte(&s, key, 0, &data) && data == source[127]);
    REQUIRE(retire_loan(&s, key));
    uintptr_t second = (uintptr_t)s.base;
    REQUIRE(retire_map(&s, 2, false) && s.releases == 2);
    REQUIRE(no_live_region(second));
    printf("PASS %u controlled range/token cases, %u valid; RO VM permissions, frozen offset bytes, logical tail exclusion, live-loan/stale-token refusal and exact release\n", trials, accepted);
    return 0;
}
