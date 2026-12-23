# Native Apple source reuse: portable core subset

This is an opt-in, reproducible **source-reuse experiment**, not a new
core replacement or a full std port. Exact evidence base: 903743142a8a55bb3104202fdd5b29de83149a58
(Apple ARM64 native Stage0).

The existing, modeled Apple core root is copied unchanged except for
two explicit module declarations. The following upstream source slices
are copied **byte-for-byte** from this checkout at run time:

* library/core/src/num/limits.rt integer-only prefix. This includes
  primitive min/max constants, original min_value() and max_value()
  macro expansion source, and primitive alias modules. The independently
  tracked floating-point suffix is not selected.
* library/core/src/option/combine.rt suffix containing the original
  Option<(T,U)>::unzip and Option<Result<T,E>>::transpose generic impls,
  their bodies and contracts. Earlier xor/zip methods require the
  currently absent generic Drop trait stack and are deliberately not
  selected; no weakened replacement is provided.

The generator records source and output SHA-256 hashes and exact byte
offsets. source-receipts.json is the verified run's receipt. The
unselected portions are not described as compiled or skipped. Both
source slices preserve upstream code and attribution; the first
original source file retains its header, the second's attribution is
recorded by its original file path/hash. No upstream source changes,
no blanket target override, no copied method implementations.

## Verified run

run.sh uses the existing Apple Stage0 backend, real core/app crates,
one job, and **empty** skip/uncompiled allowlists. It checks that the
raw skip/stub files are also empty (not just the filtered allowlists).
The actual smoke application uses native black-box input and tests
integer bounds including signed/unsigned/usize, both unzip branches,
and all three transpose branches.

At tested base:
- Stage0 completed with exit 0; native Mach-O app returned **37**.
- All four files skipped, skipped.paths, stubs, uncompiled contained
  zero lines; no stub or skip permitted.
- Backend Entering.antt admitted 64 declarations, 0 rejected, 0 holes.
  Linked image Image.antt admitted 9/0/0; classification uses unchanged
  Stage0 proof settings. Ad-hoc native code signature verified with
  codesign --verify --strict.
- Native function path query resolved actual compiled item IDs to
  core::portable_options::_::unzip and ::transpose, and original
  portable_limits constants/methods (see compiled-paths.txt).
- Published binary SHA256:
  2efb8127bf8af12624758014a32dcd521a1251f13e77472d2b0177fe536d5a12.
  The run's source identity was checked and successfully resumed once
  after a transport disconnect without altering source or work area.

This is Stage0's existing --unproved mode: frontend translation
and real backend/image proofs, **not** a proof of Rust-style borrows
or the original library contracts. No claim that all types or generic
instantiations work, full core parity, or production std readiness.

## Next strict port blockers

The original core is 394 source files, 2,026,103 bytes. The project's
existing Linux bootstrap itself allows 52 core skip entries and eight
core uncompiled paths. These are evidence of existing strict-port
blockers, not results from a full Darwin build (that was intentionally
not launched). Detailed source inventory is in audit.json.

Priority:
1. Resolve 48 tuple array conversion macro headers/from methods;
   three nonzero-cast headers and one any-outline undecided bound.
   These are existing upstream allowlist rows, not Darwin syscall bugs.
2. Resolve eight core uncompiled operations (mul_add, sqrt, to_u128,
   ceil/floor/round/round_ties_even/trunc) and then run the complete
   original core with empty allowlists. Several are already under
   separate native math work; prove source lowering rather than infer
   support from a new instruction.
3. Extend exact portable source subsets behind genuine Drop/trait
   semantics, then iterators/slices and ownership APIs. Do not replace
   generic ownership by fake traits or erase contract bounds.
4. Port std semantic API to real Darwin platform contracts. Existing
   std/src/os/linux.rt, filesystem and network implementations encode
   Linux-specific layouts/flags/io effects. The original std declares
   301 syscall names; the mini Apple core declares 26, of which 23
   names overlap. This is a name inventory, not measured semantic
   support; Linux names must not be redirected blindly.

The current standalone limits/option candidate is deliberately small
enough for strict reproducible source reuse without the full compiler
self-host workload. audit.py regenerates the inventory for another
revision.
