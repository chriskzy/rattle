# Bounded two-buffer Darwin positional read qualification

The production qualification specializes only `preadv` (exactly two
positive, disjoint, caller-owned buffers of aggregate <=64 MiB, aligned
descriptor array, nonnegative signed-int fd and offset+extent signed bounds).
It does not enable other vector calls, raw memory mapping or arbitrary FFI.
Previously the native Darwin table described only flat descriptor storage
and refused the actual indirect read. That refusal remains for other
unqualified vectored calls.

The independent reference reuses Linux `Vectored.buffers_in`, which carries
source pointer identity through the iovec byte list. The new production
`PairRead` parser is separately shown equivalent to that exact narrower
reference; it does not create source allocation identities from pointers
reconstructed out of numeric addresses. Successful decoding of each of the
four 8-byte fields proves that all 32 source bytes were initialized, and
numeric agreement with bounded actual RAM bytes proves that the native
and source footprints agree while their provenances remain independent.
The old unconditional flat-row list/footprint lemmas are retained for flat
rows, not misleadingly applied to the new indirect row.

Concrete source cases use actual `World.start_call` and `fill_buffers`.
Native cases use `LibSystem.prepare_call` and `reply_memory` with readable
descriptor bytes, separately writable destinations, exact aggregate count,
short-prefix/EOF/error replies and untouched tails. A direct test for an
erroneous nonzero second prefix (despite the total fitting in the first
buffer) was added after a mutation initially escaped the earlier controls.
General source-program verification is not claimed; the mini Stage0 source
fixture is compiled with --unproved, just like adjacent frozen-file gates,
while model, backend and linked-image proofs are checked.

Run `ANTT=/path/to/antt ./check.sh`. The 96-declaration model checks the
independent reference, production comparison, concrete source/native
fixtures, and five reference plus five production mutations. The latter
are actual temporary copies of Darwin's host/row projects with
read/write rights, alias/null refusal or exact second-prefix rule removed,
and each must fail the named theorem, not simply fail import resolution.
On Mac the script also executes a Rust Darwin kernel control across 1,180
complete/partial/EOF cases and two errno cases, with sentinels and unchanged
descriptor position. The signed source workload and matched Rust throughput
measurements are in the separate adjacent `macos-preadv-pair-source` fixture.
