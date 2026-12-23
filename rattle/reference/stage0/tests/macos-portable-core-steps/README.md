# Original integer Step and CountedStep traits on native Apple Stage 0

Base ef68d8048b3723af4c2cd5999ff7ac32463bdcff. Exact unchanged traits
from production iter/step.rt (Step and CountedStep declaration span), and
the entire original iter/step/integers.rt implementations, with exact
production integer limits and Drop dependency spans. Their original ghost
rules/requirements are preserved. The generated overlay only appends module
wiring and public reexports; no new trait or weakened contract. Generic
T:Step and T:CountedStep callers resolve to actual original integer impls;
the complete Range/Iterator stack is not claimed.

Fresh original compiler run: 12 MIR batches and zero skipped/stub functions,
but the generated image proof refused `covers_bodies`. The AnTT checker
trial explicitly admitted the declaration after additionally unfolding
`RattleMini.Operands.callee_code`, but, correctly, did not retain its trial.
See attempts/01-missing-callee-unfold. The one-name unfolding addition to
the actual bootstrap/arm64/Compiled.antt template makes that computation
visible. No proof equation, cap, platform rule, or theorem weakened.

Fresh strict rerun: backend 64 admitted/0 rejected/0 holes, image
9 admitted/0 rejected/0 holes; 12 MIR batches, all four raw skip/stub
receipts zero bytes. Signed executable verified and exited 37. SHA256:
`9382668290ee63dc7d510a491dd8c0d9b70d7ff4b94b7d11187595e6496d1739`.
The run calls original forward/backward/count methods through generic trait
dispatch and successor/predecessor/greatest/is_before directly. See emitted
function IDs and trait witness arguments in compiled-functions.txt.

Native test oracle: 131,072 dynamic input pairs for unsigned and signed
paths (five returned scalars checked on each), plus extreme signed and
unsigned spans, 64-bit entire intervals, pointer-width values crossing
32 bits, and iterator endpoint checks. 1,310,752 comparisons total, all
passed. Eight subprocess invocations median 72.64ms after discarding the
first, including process launch and same-program oracle; this demonstrates
real reusable source capability, not a throughput comparison or compiler
speed gain. The prior same-source build did not publish an executable.

Stage 0 source mode is --unproved; these are backend and image proofs,
not independent proofs of production source contracts. Run with
ANTT=/absolute/path/to/checker bash run.sh and native Apple build tools.
