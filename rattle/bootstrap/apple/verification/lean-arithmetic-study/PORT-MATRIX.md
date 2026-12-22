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
| ARM64 instructions | `compiler/backend/refinement/arm64`, `bootstrap/apple/src` | Immediate ALU, integer operations, cost-aware terminal register forwarding and integer MADD/MSUB fusion verified on tested source kernels; generic instruction coverage remains incomplete. |
| Long loops/reductions | `passes/optimize`, proof/derivation | `loop-prefix-study` proves machine prefix composition and exact MIR for one fixed-count loop; opt-in compilation emits two instructions, verifies exact bytes, and rejects changed source/artifacts. General recognition and compositional loop families remain open; no blind fuel-cap increases. |
| Integer ops | `library/core/src/num`, `intrinsics`, `simd` | 32/64-bit immediate add/sub/mul, range specialization and selected power-of-two div/rem approach or match Rust on matched scalar kernels. Opt-in reciprocal u32 improves dependent latency 31–34% but not all independent throughput. Opt-in signed power-of-two bias/shift/remainder family is verified on 48 specialized and 16 fallback exports; dependent 25–33% faster than parent, Rust still faster. Generic and dynamic division and larger workload evidence remain open. |
| Bitwise/compare/casts | `library/core/src/simd/{casts,cmp,exact}` | Existing scalar subset; Lean candidates for bitwise, rotate, min, casts. Differential boundary tests; finish packed float casts. |
| Float | `logic/semantics/ieee`, `simd/floats.rt`, `intrinsics` | FP16 exact conversion studies; strict signed/unsigned i32→f32 and packed i32/u32×4→f32 now source-lowered and verified on native signed Mach-O. All eight scalar integer-to-FP32/64 ISA forms match Rust leaf instructions and independent status-bit oracle; six remaining scalar source forms, FP16 operations and fused arithmetic incomplete. Source benchmark remains 25× behind Rust due to stack homes, so source parity is not achieved. Test all binary16 encodings, rounding, NaNs, subnormals, signed zeros; no reassociation under strict IEEE. |
| SIMD/NEON & matrix | `library/core/src/simd`, O3 x86 vector lowering | NEON availability alone not source support; port verified lane arithmetic/casts, horizontal reductions, dot/GEMM tiles and feature dispatch. Measure against Rust/Accelerate and exact vs permitted numerical contracts. |
| Linker and runtime | `compiler/backend/{object,link,runtime}`, `reference/stage0` | Mach-O linking/ad-hoc signing; native signed Stage0 source file/pipe I/O tests passed (open/openat/read/pread/pwrite/lseek/ftruncate/fsync/dup/pipe). Full libc/syscalls, dynamic linking and broad error/ABI semantics remain open. |
| Heap/arena | `library/{heap,arena,bump,alloc}` | Native signed anonymous page allocation/release smoke passed: alignment, zero-fill, separate ownership, remap refusal preserves contents, and reallocation. Full heap/arena integration, growth and throughput remain open. |
| Mmap and FFI | `logic/foreign`, `logic/assembly`, platform contracts | Prior typed proof prototypes not full production implementation. Preserve ownership/lifetime, mapping identity and sync foreign-call contracts. |
| Threads/atomics | `compiler/backend/passes/atomics`, `refinement/threads`, `library/os` | Linux contract implementation; Darwin synchronization, memory order, TLS, atomics and scheduler proof work missing. |
| Whole-program/PGO | `compiler/backend/build`, `optimize`, `tools/profile` | Reuse proof-preserving specialization and profiling choices; profile collection and Mac O3 not wired. Stale profiles affect speed, not correctness. |
| Test/benchmark | Linux tests/checks, Apple `bootstrap/apple/check.sh` | Exact combined revision 462b2c483 passed 30 source/object/linked proof checks and eight native checks. Native Stage0 file/pipe and memory smoke each passed zero stubs/skips. Add source corpus, full self-host, matrix, alloc, codec workloads and comparable Linux/Rust controls. |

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
