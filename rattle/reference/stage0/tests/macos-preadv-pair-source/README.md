# Native Mac bounded two-buffer positional read

This is a narrow source-to-native capability, not a blanket Darwin vector
port. `FrozenFile.read_pair_prefix` borrows two distinct mutable arrays and
returns a real byte count or negative errno. `ReadOnlyRequest.copy_into_pair_prefix`
adds logical request bounds. Both arrays must be positive and their total
<=64 MiB. The descriptor is an internal C-layout 32-byte array of two
pointer/length pairs. There is no returned pointer, exposed fd, file mapping,
arbitrary FFI or claim of full Darwin API/compiler parity. Other vectored
calls retain their refusal. The full source is the Apple bootstrap core,
not the self-hosted compiler or a fully proved standard library.

The exact signed fixture ran complete reads, partial in the second array,
partial in the first array with the second unchanged, EOF, signed-bound
and request-bound rejection, real kernel EBADF through a test-only positive
invalid fd, and cleanup. Both paths returned exit 37, checksum 4,177,920,
and left no directory entries. Exact active MIR has one `preadv` callee;
the first attempt correctly refused missing MIR because the Apple scoped
source allowlist did not contain preadv. That failed build produced no
published native binary. The one explicit frontend registration fixes only
that name, scoped to explicit syscall attributes in bootstrap crate 0.
No other vector operations were enabled.

Build on Apple ARM64 using the standard strict Stage0 smoke workflow:

    mkdir -p /tmp/pair-fixture-src
    python3 prepare-core.py ../../../../bootstrap/apple/core.rt /tmp/pair-fixture-src/core.rt
    cp main.rt /tmp/pair-fixture-src/main.rt
    printf 'core core.rt\napp main.rt core\n' > /tmp/pair-fixture-src/crates
    # Set WORK, SKIPPED, UNCOMPILED, ANTT and JOBS per Stage0 docs.
    # Empty skip/stub allowlists; WORK outside the source manifest directory.
    # Use --unproved, --target macos, then validate final published output.
    ./check-built.sh "$WORK/macos" /path/to/pair-program /tmp/pair-fixture-src/core.rt

The checker-approved native backend (64/0/0) and linked signed image
(9/0/0) have no skips/stubs. Source contracts are not formally verified by
this mini Stage0 run; adjacent `macos-preadv-pair-study/check.sh` separately
checks the actual source/native memory model, 96 declarations and ten
mutants. Cold broader Darwin call/process tests passed 58/0/0 and 319/0/0.
Artifact SHA256: `a745861575cc984bd1075f25b1a24074615ba0454756eb142447d6ef6fc49eee`
(expected compiler inputs at the build, no hash portability claim).
Rust optimized reference SHA256:
`47ce2b3a4c2ab473b0530716172c5ce4a2de6b9e07f957df5beabf93e86b9b49`.

## Matched performance control

The immutable 262,144 byte private backing file is warmed from the same
program's setup; each variant reads the same 16,384 changing-offset pairs
of 128-byte arrays (4 MiB logical bytes) and verifies two sample values
per pair against the same independent fixture data. The two-scratch
variants perform two exact reads per pair (32,768 logical reads with retry
where necessary); the vectored variants perform one direct preadv per pair
(16,384 logical reads). This is a cached file workload, not actual physical
storage throughput or syscall trace count.

25 paired randomized rounds after four warmups, process CPU / wall:

| Variant | CPU ms | Wall ms | Repeat CPU ms | Repeat wall ms |
|---|---:|---:|---:|---:|
| Rattled separate pread | 13.981 | 13.994 | 14.240 | 14.279 |
| Rattled native preadv | 10.081 | 10.095 | 10.266 | 10.359 |
| Rust separate pread | 9.313 | 9.368 | 9.423 | 9.470 |
| Rust native preadv | 5.812 | 5.860 | 5.965 | 6.041 |

Rattled native pair read used **27.9% less CPU** than its separate-read
baseline (1.387x throughput at identical logical bytes), winning every
paired CPU/wall comparison in both passes; repeat −27.9%. It still used
73.4% more CPU than the matched optimized Rust pair implementation (repeat
72.1%). No Rust superiority or general compiler-wide gain is claimed.
The raw rows in results.json and repeat.json preserve randomized order and
each exact checksum; build the Rust reference with `rustc -O reference.rs`.
Run `python3 compare.py --rattle /path/to/pair-program --rust /path/to/reference
--out results.json` for a new comparison.

### Current integrated requalification, 22 Dec 22:20 UTC

Exact signed image SHA256 `5cf90e1ee777ecd134a3c7df2ad6b56e9fe19775f2f29d3b4a6fc1dccea39dfc` passed normal backend 64/0/0, image 9/0/0, zero skips/stubs, both signed modes and cleanup. Actual MIR has exactly one bounded preadv entry. The third 25-pair comparison with current compiler and Rust `--edition=2024 -C opt-level=3 -C target-cpu=native` measured CPU 14.498 → 10.249 ms (−29.3%, 25/25 wins), Rust scratch 9.800 and vectored 6.076 ms (69% more CPU than matched Rust). Wall 14.875 → 10.367 ms, Rust 10.154/6.213 ms; 24/25 wins vs own scratch, 0/25 vs matched Rust. This qualifies the narrow source/native path, not general FFI, mmap, or compiler-wide parity. Raw randomized results in integrated-current.json.
