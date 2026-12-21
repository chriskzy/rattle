# Apple Arm64 mixed FP16 and resize primitives

This patch teaches Rattle's **Arm64 machine model and encoder/decoder**
about the 128-bit destination forms of FMLAL/FMLAL2 and FMLSL/FMLSL2.
It also adds two unsigned pairwise widening forms (8-bit to 16-bit)
and two rounded-narrowing forms (16-bit to 8-bit, shifts 1–8).
The 64-bit FP vector forms, first-class FP16 MIR, and automatic
selection from ordinary Rattle matrix/resize source are not added.

## Behaviour and scope

- FP16 inputs widen exactly before multiplication; the product and the
  FP32 accumulator are combined with one FP32 round-to-nearest-even.
  Read all inputs before replacing the destination register.
- Existing floating-environment model: no traps. These hardware checks
  additionally require **FPCR = 0**. NaN arithmetic is compared by
  class, not payload; FPSR status and feature dispatch are not modelled
  by the new operations. Use only on a CPU with the required Arm feature.
- Separate scalar widening fixture preserves signed zeros and infinities,
  and quiets NaNs while retaining the sign and nine payload bits. Its
  six Rattle exports check as an object. The C class dispatcher is
  tested separately; callers should use it, not invoke a class-specific
  helper directly.
- A generated 4×8 rank-one accumulation and a generated 32→16 pixel box
  leaf demonstrate the encodings on Apple Silicon. They are fixed
  instruction lists emitted through Rattle's encoder, with AnTT checking
  that their encodings decode back to the same lists. The C test supplies
  valid non-overlapping buffers. These are **not** universal source-to-
  machine proofs of a general matrix multiply or video scaler.
- Matrix accumulation is deliberately serial along K. One regression
  distinguishes 0 in the reference order from 1 after reassociating
  the reductions; changes to that order need an explicit numeric policy.

See the [Arm FMLAL/FMLAL2 specification](https://support.arm.com/documentation/ddi0602/2022-06/SIMD-FP-Instructions/FMLAL--FMLAL2--vector---Floating-point-fused-Multiply-Add-Long-to-accumulator--vector--)
for the ISA and feature contract.

## Rerun

Build AnTT locally (see the Rattle README), then from the repo root:

```sh
export ANTT="$PWD/antt/target/release/antt"
"$ANTT" check --no-cache rattle/compiler/backend/refinement/arm64/tests/src/Mixed16.antt
"$ANTT" check --no-cache rattle/compiler/backend/refinement/arm64/tests/src/Lib.antt
"$ANTT" check --no-cache rattle/compiler/backend/refinement/darwin/src/Instructions.antt
bash rattle/compiler/backend/refinement/arm64/tests/mixed16/check.sh
```

The harness compares 3,328 native vector results with the model and
rejects a deliberately corrupted high lane. The emitted tile and box
are run directly: 73,472 FP32 tile results and 65,536 byte-exact box
results, with canaries. The widening oracle checks all 65,536 encodings.

## Next compiler and media gates

1. Add a typed MIR intrinsic for widening mixed multiply-accumulate and
   a valid target/FP environment contract. Connect its normal lowering
   to these checked instructions, then prove bounded vector loads,
   stores and alias behavior through that entry point.
2. Move K inside a general tiled loop. Keep the emitted fixed tile as a
   reference; require directed rounding cases, odd tails/strides,
   full model accuracy and an optimized native baseline before promotion.
3. For video, profile a real target workload before replacing FFmpeg
   paths. Compare matched codecs, settings, output quality, CPU/hardware
   use and end-to-end wall time. Our previous approximately 20% faster
   isolated NEON resize was not a measurable total transcode gain.
