# Proof-backed loop scheduling proposal (design only)

## Why another arithmetic identity is insufficient

The verified 5552-byte checksum body is a concrete diagnostic: 362 static source-machinery instructions across its hot region, including 175 loads/stores and 161 SUB placements, versus a five-instruction Rust loop. An alternative equation changes little until the general native compiler represents loop variables in registers across iterations. The grouped weighted-four variant actually worsens measured performance despite the exact identity. More algebra alone is not the first target.

## Smallest generalizable candidate

1. Detect a single-entry natural loop with one latch, a bounded count, no calls, and a straight-line arithmetic body; initially allow exclusively wrapping u32 state, checked induction and fixed input-independent exit. Find the actual source/MIR local identity of each loop-carried value rather than matching instruction bytes. Refuse escaping or aliased addresses, indirect control, observable memory accesses, flags/FP effects, or unsupported arithmetic. Identify live-in, live-through and live-out values from the MIR. The Adler body has state, A, B, and counter; constants are loop-invariant.
2. Preheader loads current values from their proved homes; reserve registers according to existing ABI and backend ownership rules, and hoist constant materialization. For local scalar values whose addresses were materialized solely by compiler lowering, prove those temporary addresses cannot be observed or escape. Promote only on that evidence, not on a general alias assumption.
3. Prove the two states are related at the loop header: untouched memory/rights/registers observationally equal, each promoted logical local equals its register's exact bit-vector value, other local homes may be stale only if unobservable. Prove one original body iteration and one new register-body transition produce the same logical locals and permitted effects. The latch decreases remaining trip count exactly; preserve zero-iteration behavior and final exit comparison. Any arithmetic overflow behavior must match: wrapping machine arithmetic is appropriate only for original wrapping operations or checked operations with a proved range, e.g. the bounded checksum accumulator.
4. On all supported exits spill live-outs back to their exact original homes before continuing through the old compiler continuation. Prove dead homes do not matter; unpromoted exits retain the existing implementation. Explicitly prove no unexpected exception, unchanged memory outside those homes, exact stack/return invariants, preserved source faults, and same final return. The normal linked-image proof remains mandatory.
5. Start with exact instructions the existing model already understands rather than inventing a wide proof relaxation. Only after the loop simulation composes with the production invariant and continuation should MADD and shifted ADD be selected in this context. A certificate-checked rewrite is not yet a production optimization unless integrated at this control-flow boundary.

## Target schedule, matching actual optimized Rust

Preheader: w11=state, w10=A, w8=B, w16=remaining; w12=1664525, w13=1013904223. For one byte:

    madd  w11, w11, w12, w13
    add   w10, w10, w11, lsr #24
    add   w8,  w10, w8
    subs  w16, w16, #1
    b.ne  loop

The two sums remain in u32 by the independently proved 5552-byte bound, so unobserved intermediate wrapping does not change the mathematical result. The source generator's state is intentionally modulo 2^32. This is no claim of a speedup against Rust: it is precisely the Rust control's hot path. Register-residency and the closed-form counter remove repeated address formation, loads, stores, and redundant dispatch. The target here is the same schedule and whole-program parity, not a fabricated instruction-count-to-time conversion.

Outside the hot loop, the Rust control reduces modulo 65521 via a multiplication by 0x80078071 and a shift of 47, then MSUB. This reciprocal identity has a simple independent arithmetic proof candidate. Let d=65521, m=2147975281, e=m*d−2^47=31073. For 0≤x≤2^32−1, x*e≤133457518757535<2^47, hence x*m/2^47 differs from x/d by less than 1/d; the fractional part of x/d is at most (d−1)/d. The floors are equal, and the exact remainder is x−q*d. This argument is a proposal for production proof integration, not a claim that Stage0 already chooses this sequence. Since there are only two modulo reductions per 5552 bytes, priority should remain the inner loop's simulation and register homes.

## Release checks

- Check exact optimizer shape, divergent branches and unsupported side effects fail closed.
- Preserve independently tested zero, one, boundary and arbitrary valid trip counts; max checksum state and full byte range; arbitrary seeds, same externally visible exits. Include deliberately changed product/order/counter/memory read as proof mutation controls.
- Compare default exact-image bytes, opt-in new image proofs, old source/linked regressions; run matched Rust -O3 with the same input and launch harness. Do not claim general compiler speed gains from the first bounded loop.
- Keep dynamic runtime data distinct from generated inputs; use a genuine read-only bounded byte buffer once production pointer/vector contracts are implemented. No new vector fold, foreign call, or unsafe alias shortcut here.

This is an isolated mathematical/compiler design note; no competing backend edit or unverified optimizer pass is introduced.
