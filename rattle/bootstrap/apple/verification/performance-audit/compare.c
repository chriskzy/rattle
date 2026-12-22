// SPDX-License-Identifier: LicenseRef-MITNC-1.0
// Copyright (c) 2026 Chris Keasey
// Scope and prior permissions: see RATTLED.md.

#include <arm_neon.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

static double now(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC_RAW, &t);
    return t.tv_sec + t.tv_nsec * 1e-9;
}

extern void scalar(const int32_t *, float *, size_t);
extern void packed(const int32_t *, float *, size_t);
extern void rust_auto(const int32_t *, float *, size_t);

static int compare_double(const void *a, const void *b) {
    double x = *(const double *)a, y = *(const double *)b;
    return (x > y) - (x < y);
}

int main(void) {
    uint64_t fpcr;
    __asm__ volatile("mrs %0, fpcr" : "=r"(fpcr));
    if (fpcr != 0) {
        fputs("Default FPCR required\n", stderr);
        return 1;
    }

    const size_t sizes[] = {4099, 65539, 4194307};
    for (size_t j = 0; j < sizeof sizes / sizeof sizes[0]; j++) {
        size_t n = sizes[j], loops = (size_t)16777216 / n;
        int32_t *a = malloc(n * sizeof *a);
        float *b = malloc(n * sizeof *b), *c = malloc(n * sizeof *c);
        float *rbuf = malloc(n * sizeof *rbuf);
        if (!a || !b || !c || !rbuf) {
            free(a);
            free(b);
            free(c);
            free(rbuf);
            return 2;
        }

        uint32_t x = 91;
        for (size_t i = 0; i < n; i++) {
            x = x * 1664525u + 1013904223u;
            a[i] = (int32_t)x;
        }
        a[0] = INT32_MIN;
        a[1] = INT32_MAX;
        a[2] = 16777217;
        a[3] = -16777217;

        scalar(a, b, n);
        packed(a, c, n);
        rust_auto(a, rbuf, n);
        if (memcmp(b, c, n * sizeof *b) || memcmp(b, rbuf, n * sizeof *b)) {
            fputs("Scalar/packed mismatch\n", stderr);
            free(a);
            free(b);
            free(c);
            free(rbuf);
            return 3;
        }

        double s[12], p[12], rs[12];
        for (int r = 0; r < 12; r++) {
            for (int trial = 0; trial < 3; trial++) {
                int mode = (r + trial) % 3;
                double t = now();
                for (size_t k = 0; k < loops; k++) {
                    if (mode == 2)
                        rust_auto(a, rbuf, n);
                    else if (mode == 1)
                        packed(a, c, n);
                    else
                        scalar(a, b, n);
                    __asm__ volatile("" ::: "memory");
                }
                double dt = (now() - t) / (loops * n) * 1e9;
                if (mode == 2)
                    rs[r] = dt;
                else if (mode == 1)
                    p[r] = dt;
                else
                    s[r] = dt;
            }
        }
        qsort(s, 12, sizeof(double), compare_double);
        qsort(p, 12, sizeof(double), compare_double);
        qsort(rs, 12, sizeof(double), compare_double);
        printf("n=%zu scalar %.3f packed %.3f rust %.3f ns/lane bitexact=%zu\n", n, (s[5]+s[6])/2, (p[5]+p[6])/2, (rs[5]+rs[6])/2, n);
        free(a);
        free(b);
        free(c);
        free(rbuf);
    }
    return 0;
}
