# Native bounded reusable read arena (Apple)

`frozen_file::ReadArena` owns positive-size anonymous pages (up to 64 MiB in
this deliberately bounded copied-reader API), independent of caller stack
allocation. `ReadOnlyRequest.copy_into_arena` validates an exact contiguous
request-relative subrange and arena capacity. Shape refusal occurs before
I/O and retains the previously published prefix. Once the private transfer
starts it hides that prefix, and only full successful pread publishes the
new logical length; partial/error replies never publish partially copied
bytes. `reset` hides, but does not zeroize, old bytes. `byte` never exposes
beyond the published length and returns no pointer. `release` consumes the
owner and releases the original anonymous range. As with the pre-existing
snapshot and tile APIs, this requires the ordinary source ownership and
exclusive mutable-borrow contract, and the private immutable backing
premise. Stage 0 checks exact backend/image, not source borrow proofs.
No file-backed mmap, generic heap replacement, indirect iovec or arbitrary
FFI has been enabled.

`ArenaRead.antt` checks the typed request adapter, admission and capacity
bounds, clearing before I/O, exact completion publication, failure hiding,
reset/retirement, tail access and byte-prefix contract conditional on the
actual pread result and valid owner. Cold proof 30 declarations admitted,
zero rejected or holes. Four independently refused mutants remove clearing,
permit partial publication, expose the capacity tail or skip capacity checks.
The existing `ScratchRead` prefix theorem applies during each successful
short-read continuation. This is a bounded numeric/lifecycle model tied to
existing ordinary allocation and pread effects, not a general proof of the
kernel's data, physical storage or source ownership.

## Exact signed native fixture

The test-only generated core differs from production solely by
`fixture_bad_fd`: it invokes the *same production private transfer helper*
with fd=-1, inducing real EBADF without mutating or exposing a live owner.
The shim never enters production `core.rt`. The native fixture verifies
allocation refusal, 16-MiB mapped capacity (>8-MiB Stage 0 stack), live empty
prefix, final bytes of a larger private file, rejected shape preserving old
view, actual error invalidating old view, correct smaller successor read and
hidden tail, max index refusal, reset, capacity refusal and complete release
and scratch-directory cleanup. It uses ordinary anonymous maps, not file mmap.
The actual selected MIR had separate anonymous map function75 and unmap
function82, plus the two-site ordinary pread scratch/arena transfer functions
93/80 (no map/unmap or exposed-provenance operations in those paths).

The initial build checked backend64/0/0 and image9/0/0, but final input
identity failed after a temporary `.rt` reconstruction was accidentally put
in the crate directory. The guard correctly refused publication; the log
is retained and no intermediate image was executed. A fresh work directory
outside the crate input directory, exact fixture bytes, single-thread checker
and stable source then passed backend64/0/0, image9/0/0, no skips/stubs,
strict code signature, native checks/exit37 and cleanup. Signed native SHA256:
`eafe667f97acf0accb302deb91a40f3378a16194e6ab251018bfcf939dff7438`.
Optimized Rust reference SHA256:
`e1b9edc5486219404538cc62aab84899b853ec8caff1e414b4073d0b90820091`.

## Matched native contiguous batching benchmark (M4 Max)

All four modes create the same 262,144-byte private file, run 64 rounds
rotating the same four 64-KiB start offsets, copy the same 4,194,304 logical
bytes, sample/check one byte in each of 16,384 logical 256-byte tiles, and
produce the identical checksum 2,097,152. Fixed scratch modes issue 16,384
positive 256-byte logical pread requests, batched arena modes issue 64
64-KiB logical pread requests (additional native preads are possible on short
reads; not an OS syscall trace). The 16-MiB scratch allocation, file
creation/validation/destruction and initial correctness checks are outside
timed intervals. Both Rust controls use optimized `FileExt::read_exact_at`
with the same tile/batch input/output checks and CPU/wall clocks. This is
an immutable warm-file copy workload, **not physical storage throughput**, an
allocation speed estimate for every workload or zero-copy mmap.

Four warmups, 25 randomized paired rounds. Independent 25-round repeat with
a different seed preserved the result. Timings include source wrapper and
sampling work within each mode; Rust batch is the strongest matched comparison.

| Mode | Initial median CPU ms | Repeat median CPU ms |
| --- | ---: | ---: |
| Rattle per-tile scratch | 7.123 | 7.119 |
| Rattle batched reusable arena | 2.017 | 2.019 |
| Rust per-tile scratch | 4.724 | 4.696 |
| Rust batched arena | 0.144 | 0.140 |

Initial wall medians 7.160 / 2.036 / 4.823 / 0.183 ms; repeat
7.139 / 2.024 / 4.781 / 0.169 ms in the same order. Rattle's batched arena
reduces its own median CPU time by 71.7% (3.53x throughput, 50/50 pooled
paired CPU and wall wins). It also beats Rust's **unbatched** path, an
algorithm difference, not a language comparison. On the *same batched
algorithm*, Rattle's CPU time remains approximately 14x Rust, and it wins
zero runs against batched Rust. Source interpreter-like frame/sampling
overhead is still material. No general Rust superiority claim.

## Reproduce

From `rattle/` with the Apple Stage 0 tools as documented in
`reference/stage0/README.md` (Bash 5/GNU coreutils/sed and absolute `ANTT`):

```sh
fixture=reference/stage0/tests/macos-frozen-arena-source
out=$(mktemp -d)
mkdir "$out/crate"
python3 "$fixture/prepare-core.py" bootstrap/apple/core.rt "$out/crate/core.rt"
cp "$fixture/main.rt" "$out/crate/main.rt"
printf 'core core.rt\napp main.rt core\n' >"$out/crate/crates"
touch "$out/skips" "$out/stubs"
WORK="$out/work" SKIPPED="$out/skips" UNCOMPILED="$out/stubs" JOBS=1 \
  reference/stage0/stage0.sh --unproved --target macos "$out/crate/crates" "$out/program"
"$fixture/check-built.sh" "$out/work/macos" "$out/program" "$out/crate/core.rt"
"$fixture/check-proof.sh"
rustc --edition=2024 -C opt-level=3 -C target-cpu=native \
  "$fixture/reference.rs" -o "$out/reference"
python3 "$fixture/compare.py" --rattle "$out/program" --rust "$out/reference" --out "$out/measurements.json"
```

Keep all additional `.rt` outputs outside `crate/` during the build, and do
not edit any tracked toolchain source until the final identity check passes.
Raw matched runs are `measurements.json` and `repeat.json`.

### Integrated source requalification, 22 Dec 22:16 UTC

On the current default scalar alias compiler, the exact signed image SHA256 is
`7c749386dfbcfd89b09a79ac6c9e2e854ded585bc26b030e284f955ead27b90f`.
Image proof admitted 9, rejected 0, holes 0; native check-built passed allocation,
release, scratch and transfer, exact output and cleanup; zero stubs/skips.
25 randomized four-way trials (`integrated-current.json`) measured median CPU
6.783 ms Rattled scratch, 1.933 ms Rattled arena, 4.628 ms Rust scratch,
0.144 ms Rust arena. Rattled arena won every pair against both scratch paths
and lost every pair against the equally batched Rust control. This is 3.51x
own-baseline throughput and 2.39x unbatched Rust; matched Rust remains 13.42x
faster. Wall 6.803/1.942/4.684/0.187 ms respectively. Logical cached file
transfers, not physical disk throughput. No compiler-wide parity claim.
