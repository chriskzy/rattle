# Verified scalar int32 / uint32 to binary32 source lowering on Apple ARM64

The Mach-O Stage 0 backend now selects native `SCVTF S0,W0` / `UCVTF S0,W0`
for strict copy-local scalar casts to binary32. The exact recognizer checks both
local homes (types, 4-byte sizes, frame bounds, disjointness), then emits the
existing verified frame address sequence, `LDR W0`, native cast and `STR S0`.
Existing `Simple.simple` assignment paths take priority. The general source
backend does not yet accept 64-bit integer casts or destination binary64;
these six remaining signatures are covered only at the ISA level.

The checked frame simulation carries the ordinary memory rights and register
invariants through the exact emitted bytes. It preserves FPCR at its required
default, models sticky IXC, writes exactly four destination bytes, proves the
MIR cast using actual source data from the frame, establishes exact result
typing, and rejoins the ordinary `Ready` continuation. Missing sources remain
MIR faults. No proof cap, safety gate, or supported-body fallback is weakened.

## Validation, December 22, 2026

* `Control.antt` cold proof: 66 declarations admitted, zero rejected, zero holes.
* Exact machine frame proof, typed source/target proof and normal activation
  continuation included in the checked source proof.
* `gate.antt`: 15 declarations admitted, zero rejected and zero holes; both
  valid signatures plus wrong mode, width/format, signedness, missing local,
  overlap, size and out-of-bounds controls rejected by the narrow recognizer.
* Signed Stage 0 Mach-O smoke: 0 stubs, 0 skips, code signature verified,
  exactly 3 SCVTF + 3 UCVTF instructions, exit 37. Four explicit edge cases
  and two independently calculated checksums over 65,536 signed and 65,536
  unsigned inputs passed. Checksum coverage is not per-value comparison; the
  independent 1,836,032-result ISA oracle test covers exact bits/status.
* The existing frontend qualification still applies: Stage 0 is an unproved
  source-to-MIR frontend; the generated image proof establishes the supported
  MIR backend and resulting executable, not arbitrary source claims.

## Run

From the root with Apple tools, Bash 5, GNU coreutils and sed, and a built AnTT:

```bash
export ANTT=/path/to/antt
bash rattle/reference/stage0/tests/macos-scalar-cast/check.sh
```

The existing `source-cast-benchmark/run.sh --try-scalar` can now build the
scalar loop instead of excluding it as unsupported. No speedup over a prior
scalar source baseline can be claimed: there was no valid prior executable.
The reference compiler still materializes stack homes; optimized Rust's
register-resident loops remain the strong performance target. The eight
single-instruction ISA leaves were already found instruction-identical to Rust.

## Width/format generalization, same day

The initial signed/unsigned int32 → binary32 path has now been generalized in
one shared `ScalarCastPlan` and machine/typing/continuation proof, not six
additional independent copies. The recognizer selects all four integer kinds
(i32, u32, i64, u64) and both `binary32`/`binary64` destinations. Source and target
homes are checked independently for 4 or 8 byte accesses. Mixed-width disjoint
frames are checked according to their actual widths. The `gate.antt` corpus
now covers eight valid signatures, two mixed-width adjacency/overlap controls,
and wrong width/mode/format, size, absent-local and bounds cases (27 declarations
admitted; zero rejected/holes). All other types remain on their previous paths.
The cold full `Control.antt` theorem rechecked 66/0/0 with the generic path.

The wider smoke fixture passed strict signed Mach-O execution (exit 37):
backend 64/0/0, generated image 9/0/0, zero skips and stubs, valid code
signature, all eight native conversion encodings present. Eleven explicit edges
and integer-only reference checksums for 524,288 inputs across the eight
signatures matched. Direct
64→32 rounding has a sentinel where going through a binary64 temporary would
produce the wrong bit: 4,611,686,293,305,294,849 must round to `0x5e800001`.
The existing 32-bit source benchmark remains a historical measurement; no
performance claim is made for the six additional source signatures until a
matched workload is timed.

The stage0 runner now retains its WORK and logs on failure. A previous smoke
receipt diagnostic mistakenly matched `declarations` instead of AnTT's literal
`declaration(s)`; the corrected regular expression preserves a true success
or failure result without skipping any other gate.
