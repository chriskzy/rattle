# Original Option/Result and memory replacement helpers on Apple Stage 0

Source parent e427fc6944b83b496e08e5045db2880b361b7b1f. Exact method spans
from the production Option/Result modules, the complete option/combine.rt,
original mem::replace and mem::drop functions, exact production generic
load/store intrinsic declarations, and real Drop language trait and
copy/mutable-reference contracts. Every imported method body and contract
retains its source bytes. Glue joins impl containers only where unrelated
methods are intentionally omitted and inserts the original declarations
into the existing mini-core mem/intrinsics modules. Source receipts
record original offsets and hashes and all assembled modules/anchors.

The existing mini Apple Option and Result enum representations are used,
not the full production enum derive stack. The scope is the original
methods instantiated for Copy u32 payloads and actual shared/mutable
references. Closure-adapter/panic/Clone/Default/iterator/From and
question-mark paths remain unselected. Non-Copy resource ownership and
full production derive semantics are not established by this fixture.
None is silently substituted by an invented trait or stub.

Native smoke groups (16,384 varying values × four variant pairs per
family): 65,536 Option and 65,536 Result groups, all pass. Includes
Some/None and Ok/Err predicates, read/write borrowed payloads, Option
copied/replace/take (including empty take), unwrap_or/ok_or, logical
and/or/xor, zip/unzip and transpose; Result ok/err/unwrap_or/and/or.
The arithmetic/variant oracle is directly encoded independently from
the implementation. Real mem::replace uses original load/store calls.

Fresh strict backend proof 64/0/0, image 9/0/0, 8 MIR batches, 34 emitted
function items. All four raw skip/stub receipts zero bytes. Strict signed
native exit37. SHA256:
`fe825763491f885c19f854c4f0992d27ade862a9b259a7c4664ea8ff3a47ca30`.
Six native invocations median 82.13ms excluding first, including startup
and oracle. No comparative performance claim or full stdlib parity.
Native actual source mode remains --unproved: backend/image proofs checked,
not source-level contracts/borrow verification. No production backend
changes needed on this branch.

Run with ANTT=/absolute/path/to/antt bash run.sh and Apple tool prerequisites.
