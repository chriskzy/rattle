Linux scratch-buffer experiment; this is a C/libc/Linux proxy, not a benchmark of Rattle's allocator.
Host: native AMD EPYC 9V74 cloud Linux x86_64, Linux 6.18.64, GCC 14.2.
Source: scratch_proxy.c.
Build: gcc -std=gnu17 -O3 -Wall -Wextra -Werror scratch_proxy.c -o trial
Frame commands: ./trial SEM WORKLOAD [ARM].
SEM=0 full copy plus 17 initialized padding bytes; SEM=1 sparse reads/writes requiring zeroes elsewhere.
WORKLOAD=0 full 12,441,600-byte I420-size buffer; WORKLOAD=1 seven sizes from 16,391 to 12,441,600 bytes.
Frame arm 0 fresh anonymous mmap + unmap; arm 1 preallocated scratch; arm 2 malloc/free (which is warm in the paired test).
The paired CSVs have no header: sem,workload,arm,bytes,elapsed_ns,minor_faults. Arm order rotates each of 72 rounds.
Independent-process RSS result files rss-SEM-ARM.txt report process peak KiB (including source and program).
Growth command: ./trial growth. Its rows are growth,0,arm,bytes,elapsed_ns,minor_faults.
Growth arms: five realloc increments; reserve full size once; persistent. Growth timing excludes the final free and content check.
Frame verification compares all payload and padding bytes before timing, after poisoning reusable scratch.
The intentional source faults removed the padding store or sparse-path explicit clear. Both were rejected.
