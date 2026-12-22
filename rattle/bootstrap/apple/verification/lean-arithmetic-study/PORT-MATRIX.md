<!-- SPDX-License-Identifier: LicenseRef-MITNC-1.0 -->
# Linux → Apple ARM64 complete-port roadmap

Status at this branch, not a claim of upstream support. Rattle's native
Linux compiler has the dev/O3 optimizers and verified x86 backend. The
Apple path has two separate implementations: reference Stage0 Mach-O
and the specialized Apple scalar/leaf object compiler. The goal is a
complete verified native Mac toolchain, not just faster isolated leaf
calls. Each row needs supported source, verified compiled bytes, native
correctness and representative performance measurements. Compare to Rust
on each host as well as absolute time on suitable matched hardware.

| Subsystem | Existing Linux machinery | Apple status / next concrete gate |
|---|---|---|
| Bootstrap/self-host | `bootstrap/`, `reference/stage0`, `compiler/driver` | Signed Stage0 Mach-O smoke and proof, no complete self-host; bootstrap actual compiler and check deterministic O3 rebuilds. |
| Safe Rust dialect/contracts | `compiler/borrowck`, `proving`, `logic/ownership`, `docs/BY_HAND.md` | Partial reference frontend; port full requires/ensures and borrow obligations, propagate proved range/alignment/no-alias facts to optimizer without introducing assumptions. |
| MIR optimizer | `compiler/backend/passes/{quick-specialize,optimize,common}` | Mostly architecture-neutral; reuse specialize/resolve/inline/propagate/promote/control/split, retain fallback and derivation theorem. Wire real Apple O3 path. |
| ABI and register allocation | `compiler/backend/codegen/{quick,optimizing,baseline}`, `abi` | Verified scalar leaf and reference framed code; broader allocator, spills, aggregates, indirect calls and stack contracts unresolved. |
| ARM64 instructions | `compiler/backend/refinement/arm64`, `bootstrap/apple/src` | Immediate ALU, integer operations, scalar fixed-count small loops; prove MADD and cost-aware addressing, constant div/rem and wider cast lowering. |
| Long loops/reductions | `passes/optimize`, proof/derivation | `loop-prefix-study` proves machine prefix composition, but concrete invariant, corresponding MIR and export integration missing. Do not raise one fuel cap blindly. |
| Integer ops | `library/core/src/num`, `intrinsics`, `simd` | 32/64-bit immediate add/sub/mul and power-of-two div/rem have matched Rust microbench parity; generic div/rem slower. Prove range-specialized reciprocal and signed bias variants before lowering. |
| Bitwise/compare/casts | `library/core/src/simd/{casts,cmp,exact}` | Existing scalar subset; Lean candidates for bitwise, rotate, min, casts. Differential boundary tests; finish packed float casts. |
| Float | `logic/semantics/ieee`, `simd/floats.rt`, `intrinsics` | FP16 exact conversion reference/studies; source general FP16/FP32/FP64 and fused arithmetic incomplete. Test all binary16 encodings, rounding, NaNs, subnormals, signed zeros; no reassociation under strict IEEE. |
| SIMD/NEON & matrix | `library/core/src/simd`, O3 x86 vector lowering | NEON availability alone not source support; port verified lane arithmetic/casts, horizontal reductions, dot/GEMM tiles and feature dispatch. Measure against Rust/Accelerate and exact vs permitted numerical contracts. |
| Linker and runtime | `compiler/backend/{object,link,runtime}`, `reference/stage0` | Mach-O linking/ad-hoc signing and bounded Darwin calls; verify full libc/syscalls, dynamic linking and error/ABI semantics. |
| Heap/arena | `library/{heap,arena,bump,alloc}` | Mac allocator integration missing; existing arena owned lifetime enables batch reuse and explicit trim, no blanket policy change. |
| Mmap and FFI | `logic/foreign`, `logic/assembly`, platform contracts | Prior typed proof prototypes not full production implementation. Preserve ownership/lifetime, mapping identity and sync foreign-call contracts. |
| Threads/atomics | `compiler/backend/passes/atomics`, `refinement/threads`, `library/os` | Linux contract implementation; Darwin synchronization, memory order, TLS, atomics and scheduler proof work missing. |
| Whole-program/PGO | `compiler/backend/build`, `optimize`, `tools/profile` | Reuse proof-preserving specialization and profiling choices; profile collection and Mac O3 not wired. Stale profiles affect speed, not correctness. |
| Test/benchmark | Linux tests/checks, Apple `bootstrap/apple/check.sh` | Mac C/Swift + proof artifacts pass current scalar subset; add source corpus, full self-host, matrix, alloc, codec workloads and comparable Linux/Rust controls. |

## Definition of done
1. Complete native bootstrap, compiler+standard-library feature tests and
   proof-backed optimized Mach-O generation for the supported contract model.
2. All portable semantic tests and explicit platform tests pass; unsupported
   features documented and resolved, no hidden proof bypass or assumed aliasing.
3. Representative warm workload comparisons including codegen, compile/proof
   performance, integer/FP/SIMD, allocation, matrix, IO and full applications;
   retain repeatable gains without regressions. Same work, identical semantics
   or predeclared tolerance and comparable CPU conditions.
4. Investigate paths to beat Rust/Linux using independently proved arithmetic
   alternatives and profile-guided selection, not cherry-picked throughput.
