// SPDX-License-Identifier: Apache-2.0
#include <stddef.h>
#include <time.h>
#include <errno.h>
_Static_assert(sizeof(struct timespec) == 16, "Darwin timespec extent");
_Static_assert(_Alignof(struct timespec) == 8, "Darwin timespec alignment");
_Static_assert(offsetof(struct timespec, tv_sec) == 0, "seconds offset");
_Static_assert(offsetof(struct timespec, tv_nsec) == 8, "nanoseconds offset");
_Static_assert(CLOCK_MONOTONIC == 6, "monotonic clock");
_Static_assert(CLOCK_MONOTONIC_RAW == 4, "monotonic raw clock");
_Static_assert(CLOCK_UPTIME_RAW == 8, "uptime raw clock");
_Static_assert(CLOCK_PROCESS_CPUTIME_ID == 12, "process CPU clock");
_Static_assert(CLOCK_THREAD_CPUTIME_ID == 16, "thread CPU clock");
_Static_assert(EINVAL == 22, "EINVAL");
_Static_assert(EOVERFLOW == 84, "Darwin EOVERFLOW");
int main(void) { return 0; }
