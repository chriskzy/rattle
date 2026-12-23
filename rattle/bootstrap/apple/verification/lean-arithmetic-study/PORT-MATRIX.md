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
| Safe Rust dialect/contracts | `compiler/borrowck`, `proving`, `logic/ownership`, `docs/BY_HAND.md` | Partial reference frontend; byte-exact original portable core integer-limit, Option unzip/transpose and bounded 13 original unchecked integer arithmetic methods passed strict Stage0 with no skips/stubs. Exact original ASCII lexer helpers with production Drop dependencies also pass signed source (69,632 checks). Absent-Drop sentinel bug fixed; real destructors and direct-call refusal preserved. The prior refused signed within helper closure now passes unchanged. Original integer Step/CountedStep trait witness dispatch, Unicode scalar and UTF-8 encoding and selected Option/Result/mem helpers also compile as verified native source, with zero skipped/stubs; no claim of all generic core methods or source-contract proof. Port full requires/ensures and borrow obligations; propagate proved range/alignment/no-alias facts without introducing assumptions. |
| MIR optimizer | `compiler/backend/passes/{quick-specialize,optimize,common}` | Mostly architecture-neutral; reuse specialize/resolve/inline/propagate/promote/control/split, retain fallback and derivation theorem. Wire real Apple O3 path. |
| ABI and register allocation | `compiler/backend/codegen/{quick,optimizing,baseline}`, `abi` | Verified scalar leaf and reference framed code. Negative frame addressing proof lowered static instruction count 3.06%, but repeated native loop tests were 0.8–1.0% slower in child CPU, so default reverted. Recursive proved frame lowering now saves 17–28% CPU on three matched generated-source fixtures; final native binaries exactly matched measured candidates. Static instructions drop 724→504, 1129→809 and 1286→934; memory traffic remains high. Broader allocator, register residency, spills, aggregates, indirect calls and stack contracts unresolved. |
| ARM64 instructions | `compiler/backend/refinement/arm64`, `bootstrap/apple/src` | Immediate ALU, integer operations, cost-aware terminal register forwarding and integer MADD/MSUB fusion verified on tested source kernels; generic instruction coverage remains incomplete. |
| Long loops/reductions | `passes/optimize`, proof/derivation | `loop-prefix-study` proves machine prefix composition and exact MIR for one fixed-count loop; opt-in compilation emits two instructions. Three positive-stride parameter instances verify complete MIR and exact bytes, including after unrelated core definitions changed; unsupported recurrence shapes and altered artifacts refuse. General loop recognition remains open; no blind fuel-cap increases. |
| Integer ops | `library/core/src/num`, `intrinsics`, `simd` | 32/64-bit immediate add/sub/mul, range specialization and selected power-of-two div/rem approach or match Rust on matched scalar kernels. Opt-in reciprocal u32 improves dependent latency 31–34% but not all independent throughput. Opt-in signed power-of-two bias/shift/remainder family is verified on 48 specialized and 16 fallback exports; dependent 25–33% faster than parent, Rust still faster. Generic and dynamic division and larger workload evidence remain open. |
| Bitwise/compare/casts | `library/core/src/simd/{casts,cmp,exact}` | Unsigned literal rotations verified (u32 latency reduction 12–13%, u8/u16 23–25%, matching Rust on measured kernels; u64 shorter code with no latency gain). Dynamic fallback preserved; pre-existing signed rotation proof blocker remains. More bitwise/comparison and packed float paths open. |
| Float | `logic/semantics/ieee`, `simd/floats.rt`, `intrinsics` | FP16 scalar and NEON storage widening instruction model and exact native leaf proofs verified over 8,585,216 output/status comparisons; native vector identical Rust instructions, but not source FP16 arithmetic. all eight strict signed/unsigned 32/64-bit integer→FP32/64 forms and packed i32/u32×4→f32 now source-lowered and verified on native signed Mach-O. All eight scalar integer-to-FP32/64 ISA forms match Rust leaf instructions and independent status-bit oracle; Strict FP32→FP64 non-NaN source widening now verified; native leaf matches Rust, full matched process loop still 4–4.6× slower. Strict FP32/64 add/sub/mul/div now source-lowered and cold-proved with default FPCR, exact signed-rational rounding, sticky FPSR, ARM pre-rounding tininess, native NaN precedence and source strict-result fault distinction. All eight arithmetic leaves match Rust (139,536 exact native result/FPSR comparisons); full source processes still ~3.6–4.1× slower. Strict FP64→FP32 narrowing is also source-lowered and cold-verified (1,582,764 exact native output/FPSR comparisons; matching Rust leaf; full process ~4.48× slower). Strict scalar FP32/FP64 sqrt and explicit fused multiply-add now source-lowered; machine leaves match Rust and independent result/FPSR checks. Full matched scalar source loops are still substantially behind Rust; explicit FMA source ~7.16× slower on its matched launch-inclusive workload. The experimental 18→10-instruction FMA pair runs at Rust parity for independent throughput, but source selection is not yet admitted. FP16 source arithmetic and general SIMD/GEMM remain incomplete. Do not claim source parity. Test all binary16 encodings, rounding, NaNs, subnormals, signed zeros; no reassociation under strict IEEE. |
| SIMD/NEON & matrix | `library/core/src/simd`, O3 x86 vector lowering | NEON availability alone not source support; port verified lane arithmetic/casts, horizontal reductions, dot/GEMM tiles and feature dispatch. Measure against Rust/Accelerate and exact vs permitted numerical contracts. |
| Linker and runtime | `compiler/backend/{object,link,runtime}`, `reference/stage0` | Mach-O linking/ad-hoc signing; native signed Stage0 source file/pipe I/O tests passed (open/openat/read/pread/pwrite/lseek/ftruncate/fsync/dup/pipe). Public getattrlistbulk directory enumeration and native monotonic/raw/uptime/CPU clocks, resolution/checked elapsed and sleep source tests also passed. Read-only command-line argument and environment byte views use verified startup bounds and controlled inputs. Public getentropy source wrapper enforces 256-byte limit, exact successful length and transactional copy; Scalar Darwin fcntl descriptors and flags now native/source verified, including refusal of unsupported pointer commands. Full libc/syscalls, dynamic linking and broad error/ABI remain open. |
| Heap/arena | `library/{heap,arena,bump,alloc}` | Native signed anonymous page allocation/release smoke passed: alignment, zero-fill, separate ownership, remap refusal preserves contents, and reallocation. Portable copy-resize growth/shrink verified; full heap/arena integration, native remap/zero-copy and throughput remain open. |
| Mmap and FFI | `logic/foreign`, `logic/assembly`, platform contracts | Anonymous mmap rejects file-backed/wrong-shape requests; owned read-only snapshot API uses bounded pread into anonymous backing, with EOF/errno/offset/isolation checks. Typed immutable read-only file-backed lifecycle and an explicit DarwinProcess bridge verify logical length vs physical page charge, W^X, ownership and descriptor epochs (cold host 253/0/0; native controlled fixture 51,483 cases; six negative mutants rejected). A further finite typed source-world trace projects real ARM64 load/branch steps through the file-host model, and a private owned source descriptor provider is native with explicit no-writer/no-alias premise and copied snapshot fallback. This is not a general DarwinRun/MIR or a production zero-copy loader; actual zero-copy source and general FFI remain unimplemented. Preserve ownership/lifetime, mapping identity and synchronous foreign-call contracts. |
| Threads/atomics | `compiler/backend/passes/atomics`, `refinement/threads`, `library/os` | Native ARM64 atomic leaf encodings and 260,000 execution checks verified, bounded history/age-zero source-world coupling studies passed 58 declarations. General concurrent coupling, source compiler atomic lowering, Darwin TLS/scheduler still missing. |
| Whole-program/PGO | `compiler/backend/build`, `optimize`, `tools/profile` | Reuse proof-preserving specialization and profiling choices; profile collection and Mac O3 not wired. Stale profiles affect speed, not correctness. |
| Test/benchmark | Linux tests/checks, Apple `bootstrap/apple/check.sh` | Exact combined revision 462b2c483 passed 30 source/object/linked proof checks and eight native checks. Native Stage0 file/pipe and memory smoke each passed zero stubs/skips. Cold changed proofs and final native signed images continue to pass; Mac proof caching reduced a small complete native compile 145.3s→76.3–80.0s, byte-identical. This is build time, not application performance. Add source corpus, full self-host, matrix, alloc, codec workloads and comparable Linux/Rust controls. |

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

## Full compiler versus native Stage0

Source audit on 22 December 2026 (the Apple Stage0 experiments do not change these gates):
- 244 compiler .rt files explicitly declare only `x86_64-linux`; this includes
  CLI/bootstrap, resolver, MIR, prover, backend build and codegen crates. Some
  may be portable after an audit, so this is not a count of 244 independent
  defects. Relaxing target declarations alone is not equivalent to porting.
- The full baseline compiler's prologue uses x86 RSP/RBP and its machine
  generator; 43 codegen .rt files reference RSP/RBP/RAX. Reuse generic MIR
  rewrite/planning and proofs, not x86 instruction encodings.
- The existing native CLI bootstrap builds one crate at a time, reads/writes
  compiler artifacts through std, and depends on pool and generated ABI
  tables. `bootstrap/steps.sh` selects Linux via `/proc/meminfo`,
  `nproc`, and the default Stage0 target. Full core/std, heap, TLS, thread
  synchronization (futex/atomic contracts), IO and process operations need
  a platform adapter rather than a target-string change.
- The repository's documented native bootstrap requires stage 1 reference
  compilation, stage 2 full compiler, stage 3 dev and stage 4/5 O3 fixed-point
  byte comparison. Its reference README estimates about two hours on 12
  cores for the existing Linux compiler. An Apple source executable with
  checked assembly and Mach-O proof is not a self-hosted full O3 compiler.

Next milestones: (1) audited portable core subset plus Darwin source runtime
and allocator; (2) source-level contract/atomic/thread effects and host
dependency adapter; (3) bridge architecture-neutral MIR rewrites and proof
derivations into an actual ARM64 generator with verified register/spill/ABI
and Mach-O linking; (4) native bootstrap command and staged equivalence
check; (5) representative Rust/Linux matched end-to-end performance study.
Track each prerequisite independently; the verified scalar and runtime work
on this branch advances (1) and selected parts of (3), not (4).

21:24 UTC: typed unsigned leaf periodic logical mask and guarded immediate
shift/OR fusion are now verified experimentally behind `--prefer-latency`;
Morton source 43→16 instructions with 3.21M oracle checks per timing mode.
The PMULL GF(2) alternative is mathematically proved but not supported by
the ARM backend. This is not full SIMD or Rust parity.

21:30 UTC: native owned `ReadOnlyRequest.copy_into` lets an exclusive
caller use fixed reusable scratch rather than allocate a Snapshot each
request. Actual signed source, positive/partial progress and bounded
separate model proofs plus negative controls; 7.07× prior allocating
Rattled throughput, Rust still faster. This moves the usable runtime
boundary forward without enabling reserved zero-copy MIR or weakening
file ownership. The experimental actual FMA MIR promotion verifies
current Darwin block-ID equivalence, including guarded fcntl, but no
default composition or broader performance claim yet.

21:40 UTC: prevalidated owned fixed-size read tile reuses the existing
private request and status-based exact read, proves its checked arithmetic
and first-completion guard (35/0/0); native nonzero partial page exercised.
No true file-backed mapping or arbitrary FFI proof. CPU 19.5% lower than
prior scratch, still 21.8% above matched Rust. Hot/cold split rejected.

21:48 UTC: actual whole-source MIR optimizer composition studies are now
verified on Mac (FMA private-home promotion, single-use joins, copy
propagation/sweep, live-home compaction). Offline signed source image
21% less wall time, still 5.4–5.6× slower than Rust; generic source
selection remains missing. Counted register-resident Adler machine loop
proved exact but not emitted by source compiler yet. Rejected runtime
GOT variant retained, not enabled. No O3 or full self-host parity claim.

22:07 UTC: default scoped immutable frame-pointer forwarding and direct
storage setup now qualified across six actual native source fixtures,
all exact integrated signed bytes matching measured candidates. 2–10%
less paired CPU across fixtures, 360/360 paired wins, cold Control79/0/0.
General register residency, multiple aliases, control joins and full O3
remain distinct proof work; no full Mac/Linux feature parity claim.

22:11 UTC: exact opt-in source-selected counted Adler kernel now uses
existing Mach-O verifier, explicit independently checked full lowered MIR
and register-resident scalar/grouped machine proof. Grouped kernel 3.13×
prior verified scalar and close to same four-step Rust, but substantially
slower than new delayed-lane Rust. Not general register allocation or default.
