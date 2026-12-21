# Source-to-Mach-O smoke for the experimental Apple backend

This exercises ordinary Rattle source through parsing, name resolution,
MIR, code generation, checking and native execution. It first checks the
signed-lane bridge for a future packed i32→f32 lowering: the AArch64
two's-complement interpretation agrees with the language's for all
32-bit inputs and hence so does its binary32 conversion. The lemma does
not establish source selection of SCVTF.

Prerequisites: ARM64 macOS, Bash 5, GNU coreutils, GNU sed,
Xcode command-line tools and AnTT built from this revision. Put GNU tool
directories (with the unprefixed names) first in PATH. The smoke does
not install any tools, switch the system shell, or modify user settings.

```sh
export ANTT="$PWD/antt/target/release/antt"
bash rattle/reference/stage0/tests/macos-source/check.sh
```

The official reference driver requires its existing `--unproved` marker
because reference source contracts aren't proved. Do not confuse that
with disabling the Arm64 backend proof or signed-image checks: the
script still checks the original proof, verifies the ad-hoc signature,
and executes the emitted Mach-O. This smoke supplies empty allowlists
and also checks the raw skip and stub lists so an unsupported function
cannot silently pass. Expected exit: 37.

On an M4 Max, before splitting the signed/unsigned multiply-high proof,
the full backend stopped in `rt_mul_high` at the existing tactic limit.
After the split and explicit register bounds, the focused decoder proof
admitted 32 declarations and the full `Entering` proof admitted 64,
both with zero rejections and holes. The documented two-function source
built into an ad-hoc signed Mach-O that exited 37.

For packed casts, the library currently expands float-related vector
casts into scalar lanes. Do not point an integer-to-float conversion at
the existing SIMD truncating-cast name: its MIR semantics cover integer
targets. The remaining work is to connect a typed nearest-rounding
vector source operation to SCVTF with a checked load/store sequence and
a generated binary test with mixed signs and values beyond 2²⁴. Native
SCVTF uses the current FPCR and can set FPSR's sticky inexact bit. The
model supports default FPCR only; instruction selection additionally
needs evidence that this state holds across the relevant call path.
The hand-emitted NEON fixtures are controls, not completion of that path.
