/* SPDX-License-Identifier: Apache-2.0 */
#include <stddef.h>
#include <stdint.h>
/* Synchronous leaf. Borrows input, writes only one supplied staging word.
   No retention, callback, thread spawning, unmap or input writes. */
int foreign_sum(const uint8_t *input, size_t length, uint32_t *staging, int refuse) {
    uint32_t sum=0;
    for(size_t i=0;i<length;i++)sum+=input[i];
    *staging=sum;
    return refuse ? -1 : 0;  /* Exercises refusal after writing staging. */
}
