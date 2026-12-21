---
name: rattle-verify-apple-constants
description: Check shifted MOVZ constant materialization in the experimental Apple stage 0.
---

On an Apple Silicon Mac with Xcode and the repository toolchain, build
AnTT with `(cd antt && cargo build --locked --release -p antt)`. Then run
`bash rattle/bootstrap/apple/verification/constant-materialization/check.sh`.

Coverage: Apple stage 0 `Arm64.constant` and `decode_data`, and their
constant-flow interpretation in `Lib.antt`. Five mask fixtures exercise
32-bit and 64-bit shifted literals and unchanged low-halfword paths; the
Rattle Peg fixture checks packed pixel averaging. AnTT
checks the emitted object against MIR; the C harness additionally checks
100,002 inputs against direct XOR on hardware. A failing object proof or a
C mismatch is a blocker; a runtime timing shift alone is not.

Not covered: the Linux compiler, the full Apple runtime and ABI, or every
possible program that materializes constants.
