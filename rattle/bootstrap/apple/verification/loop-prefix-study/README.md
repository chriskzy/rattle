<!-- SPDX-License-Identifier: LicenseRef-MITNC-1.0 -->
# Compositional proof of repeated machine prefixes (prototype)

A full export currently needs `Arm64.evaluate` (fixed fuel 2,000),
`Darwin.pure_run` (fixed fuel 400), and `Scalar`'s 64-iteration proof
unroller. Raising one does not remove the others. This separate AnTT
module uses the existing actual `Arm64.Runs` relation and same-image
fetch requirements to compose writes, backedges and conditional branch
prefixes without evaluating each instruction in a giant `simp` goal.
`repeat_bounded` proves induction for any natural iteration count from
one parametric prefix proof; `loop_return` requires a real fetched RET at
the exit. The certificate is conditional on proof of the step invariant
and exit (not a proof of any particular generated loop). No machine
instructions are fabricated or unchecked. The proof does not yet cover
MIR semantics nor replace `ExportCheck`/`justify_export`. It therefore
does not remove compiler limits or improve runtime on its own.

Run with the same checker as the Apple backend:

```sh
"$ANTT" check --no-cache src/Lib.antt
```

Next: construct a one-step invariant for a concrete fixed-count emitted
loop in the same immutable text, prove a matching MIR step relation, and
allow this certificate to reach `justify_export` directly rather than via
the two bounded evaluators. Keep existing path for unsupported cases.

The nine declarations were admitted with zero rejected/holes. A temporary
mutation replacing `one n` with `one zero` in the induction was rejected
on the mismatched endpoint (`suc n` versus `1`), with its dependent theorem
also refused. The proof's prefix is tied to the exact image and endpoints.
