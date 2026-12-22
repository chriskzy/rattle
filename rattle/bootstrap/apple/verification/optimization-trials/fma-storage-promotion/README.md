# FMA source temporary: proved normalization study (not Stage0-integrated)

The ordinary Stage0 .rt front end currently lowers even consecutive explicit
fused operations to a forest of storage lifetimes. In the chain smoke, the
first FP32 expression is approximately:

- allocate result homes 32 and 31;
- allocate argument homes 26, 24, and 22;
- load three values from earlier local storage, store them to argument homes;
- load each argument home into locals 27, 28, 29;
- assign local 30 with strict mul_add on those locals;
- leave the three argument lifetimes, store the fused result into home 31;
- nested block loads home 31, stores into home 32, and exits;
- repeat for second FMA with homes 45, 44, 39, 37, 35 and local 43.

Consequently the strict FMA instructions are not adjacent MIR assignments.
The verified two-MIR compact selector does **not** fire on this source.

src/Lib.antt uses the existing architecture-independent optimizer's
IsPromotion / Promotes and Pass contracts with apple_arm64 declarations.
It certifies the restricted inner source shape "with_storage p {store p input;
load temp p; fused(temp, other, third)}" for both IEEE formats. The old loads
and stores become ordinary local-to-local assignments to fresh typed
locals. The strict fused operation and its fault semantics remain unchanged.
The storage scope remains, retaining address/lifetime semantics. The
pointer-escape negative proves such a reference cannot be treated as an
unrelated leaf. No new axiom, checker flag, or proof bypass is introduced.

Cold AnTT: 16 declarations, 0 rejected, 0 holes. This is a certificate for
the narrow source subshape, not an automatic rewrite or native speed claim.
It deliberately reuses the existing theorem promotion_hides rather than
inventing a second proof of private memory behavior. The checked pass
contract is architecture-neutral; the whole-program theorem requires
confined calls, argument preservation, and storage bounds from the
existing optimizer.

Next development:
1. Use the already checked promotion planner on all non-escaping argument and
   result homes of the observed wrapper; preserve shape and pointer checks.
2. Apply the checked copy-propagation and control-rearrangement passes to
   remove redundant local moves and nested control. Preserve undefined
   reads and both explicit fused-operation fault boundaries.
3. Connect the optimized function's certified Derived / Pass relation
   to Stage0's actual Activation and linked-image proof. The current
   Stage0 theorem certifies the supplied MIR directly, not a transformed
   relation. Do not silently substitute promoted bodies before proving this
   bridge.
4. Re-run both original signed source and independently evaluated typed MIR,
   inspect actual compact FMADD instructions, and measure the exact workload
   versus the old compiler and Rust. No source gain is established until
   step 4.
