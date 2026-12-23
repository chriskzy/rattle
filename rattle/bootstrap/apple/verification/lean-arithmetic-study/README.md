<!-- SPDX-License-Identifier: LicenseRef-MITNC-1.0 -->
# Independent Lean arithmetic alternative search

Lean 4.24.0 checks exact candidate identities independently. The official
checker ran on Apple ARM64. These are math equivalences, not permission to
bypass the compiler's AnTT source/object checks and not proof of an
automatic optimization. `generate.py` proposes one reciprocal per input
range/divisor and writes the product width; `check.sh` checks all candidates,
bit-vector/loop equivalences, and refuses three deliberately false identities.

- 57 input-width/divisor pairs: 171 universal proofs of quotient, remainder,
  and product-width bound. For some divisors the product requires wider
  than one register: inspect the matrix before selecting mul/high-mul.
- 17 fixed-width bit-vector proofs: wrapping arithmetic, signed div/rem bias,
  shift-add multiplies, rotates, De Morgan, min, casts, popcount step and
  common-factor arithmetic. They include overflow patterns, not sampled inputs.
- 10 loop/bridge proofs: closed-form wrapping progression, widened triangle
  product and a 32-bit-only alternative. Exact source-level correspondence is
  checked against the ordinary loop. No side effects or floating-point
  reordering are included in these lemmas.

The original wider source candidate refused the compiler's proof at narrowing.
The modulo-explicit variant provides the missing range evidence and compiles
as a verified object; no proof gate bypass. `affine-bounded.rt` and
`affine-split.rt` are separately tested source formulas, not automatically
selected by the compiler. `affine-rust.rs` has both the same formula and the
ordinary idiomatic loop; optimized Rust recognizes the latter's progression.

The full Mac-to-Linux capability and measurement plan is in [PORT-MATRIX](PORT-MATRIX.md).
Use independent Lean equivalence only to nominate alternatives; then prove
actual emitted MIR+machine code in AnTT and measure same work. FP/NEON and
matrix coverage are future work, with correct rounding/overflow/aliasing
semantics as prerequisites. No standalone math identity implies a speedup.

## Actual compiled source experiment: wrapping affine reduction

Two independently proved source formulas compile as verified Apple
objects (3 declarations accepted, zero rejected/holes each). A widened
triangle product requires explicit `%2^32` before narrowing; an alternative
splits parity and uses just u32 multiplication (`q=n/2`, factor=`n-1+n%2`).
Both match the original modulo-2^32 loop for every u32 trip count by the
Lean proofs. AnTT verifies each formula's source-to-object semantics; the
comparison to the original loop is the separate Lean theorem, not an
automatic compiler rewrite. Original non-bounded cast variant is retained
as a refused proof diagnostic, not timed.

Five-arm rotations (30 retained, 1M calls, dependent chain, M4 Max):

| Arm | First ms | Second ms |
|---|---:|---:|
| Rattled widened formula | 3.0065 | 3.0908 |
| Rattled parity-split formula | 3.0012 | 3.0525 |
| Rust same widened formula | **2.7518** | **2.7972** |
| Rust same parity-split formula | 3.4955 | 3.5752 |
| Rust idiomatic wrapping loop | 3.2581 | 3.3257 |

Rattled parity split is 14.1–14.6% faster than Rust *with the same split
formula*, and ~7.9–8.2% faster than Rust's idiomatic loop. But Rust's best
widened formula is still ~9% faster than Rattled's best. Rust already
optimizes the idiomatic loop to a closed form. Both rotations independently
check 1,394,355 candidate/controls against a widened C oracle, bounded
ordinary loop and zero/edge inputs. This is not a headline general speedup;
choose the fastest legitimate control. Disassembly identifies next target:
Rust widened formula uses integer MADD and eliminates the redundant narrow
cast/move while Rattled emits separate multiply and add.

`affine-run.sh` checks both verified objects, compiles all three Rust arms,
checks the five-arm comparison; the CSV arm order is exactly the table.
