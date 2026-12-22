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
