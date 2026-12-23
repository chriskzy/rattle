/* SPDX-License-Identifier: Apache-2.0 */
#include <inttypes.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <time.h>

uint32_t mask16(uint32_t);
uint64_t mask48(uint64_t);
uint64_t maskmixed(uint64_t);
uint64_t masklow(uint64_t);
uint64_t mask32(uint64_t);

uint64_t box2x2(uint64_t, uint64_t);

static uint64_t oracle_box(uint64_t a, uint64_t b) {
    uint64_t out = 0;
    for (unsigned i = 0; i < 4; i++) {
        unsigned s = i * 16;
        uint64_t sum = ((a >> s) & 255) + ((a >> (s + 8)) & 255)
                     + ((b >> s) & 255) + ((b >> (s + 8)) & 255);
        out |= ((sum + 2) / 4) << (i * 8);
    }
    return out;
}

static int check(uint64_t x) {
    const uint64_t y = x ^ (x >> 18);
    if (box2x2(x, y) != oracle_box(x, y)) return 1;
    return !(mask16((uint32_t)x) == ((uint32_t)x ^ UINT32_C(0x00ab0000))
        && mask48(x) == (x ^ UINT64_C(0xff00000000000000))
        && maskmixed(x) == (x ^ UINT64_C(0xf001000023450000))
        && masklow(x) == (x ^ UINT64_C(0x1111000022223333))
        && mask32(x) == (x ^ UINT64_C(0x0000abcd00000000)));
}

static uint64_t clock_ns(void) {
    struct timespec t;
    if (clock_gettime(CLOCK_MONOTONIC, &t)) return 0;
    return (uint64_t)t.tv_sec * 1000000000 + t.tv_nsec;
}

int main(int argc, char **argv) {
    uint64_t x = UINT64_C(0xfeeddeadbeef0011);
    if (argc != 2 || strcmp(argv[1], "--bench")) {
        if (argc != 1) return 2;
        if (check(0) || check(UINT64_MAX)) return 1;
        for (unsigned i = 0; i < 100000; i++) {
            x ^= x << 13;
            x ^= x >> 7;
            x ^= x << 17;
            if (check(x)) return 1;
        }
        puts("100002 inputs match the independent C oracle");
        return 0;
    }
    const uint64_t start = clock_ns();
    for (unsigned i = 0; i < 20000000; i++)
        x = masklow(maskmixed(mask48(mask32(x)))) + mask16(i);
    const uint64_t end = clock_ns();
    if (!start || end <= start) return 3;
    printf("%.6f %" PRIu64 "\n", (end - start) / 1000000.0, x);
    return 0;
}
