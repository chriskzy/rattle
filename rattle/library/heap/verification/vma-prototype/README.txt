Bounded Linux VMA reproduction, not the actual Rattle heap.

At upstream Rattle 3237c149, runtime pages.rt:65-87 chooses MADV_HUGEPAGE for a
2 MiB mapping and MADV_NOHUGEPAGE for a 2 MiB + 4 KiB mapping. An isolated
process reserves a guarded address span it owns, puts 64 pairs at guaranteed
adjacent addresses, and changes only its own per-mapping advice. This is a
controlled condition to test coalescing, not a prediction of real placement.

Build on native Linux x86_64 (4 KiB base pages):
  gcc -std=gnu17 -Wall -Wextra -Werror -O2 vma.c -o vma
  ./vma 9 >results.csv
  ./vma 9 eager >eager-results.csv

Modes: separate starts with alternating advice, separate starts with default
policy, separate starts with uniform MADV_NOHUGEPAGE, and a single arena with
uniform MADV_NOHUGEPAGE. Touching only first/last bytes limits committed memory;
eager mode touches each slice before the next slice is mapped. Each CSV holds
nine rotating rounds.

Verify maps and smaps agree, advise flags, mapped RSS, 64-byte alignment,
no overlaps, independent canaries, explicit wrong/interior/out-of-range/double
release rejection, zeroing via per-slice discard without corrupting adjacent
slices, and entire arena teardown using both procfs and mincore. Per-slice
release keeps the VMA reserved, unlike ordinary munmap. This smoke harness
does not provide a public allocator, concurrency guarantees, or temporal
safety for stale raw pointers. Keep arena lifetime explicit in a real API.

Do not change host-wide THP or vm.max_map_count to work around this experiment.
A narrow prospective Rattle fix is a caller-owned, uniformly advised
tensor scratch slab allocated once, with disjoint, aligned slices and reset
only after all borrows expire. Do not remove global runtime advice or claim
existing kernel proofs cover a new backend API. This benchmark does not
test 64 GiB allocations or actual end-to-end tensor throughput.
