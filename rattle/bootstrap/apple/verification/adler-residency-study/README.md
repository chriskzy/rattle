# Exact scalar loop residency proof for Adler hot recurrence

This is a reusable isolated proof component, not an optimizer pass or a new executable. It reuses the existing full RattleArm64.Decode, RattleArm64.Step, architectural register/memory state and retirement relation. No new model instruction, weakened proof budget, stub or source change was made.

The verified existing optimized Rust control has these exact five instruction words:

    1b0c356b  madd w11,w11,w12,w13
    0b4b614a  add  w10,w10,w11,lsr #24
    0b080148  add  w8,w10,w8
    71000610  subs w16,w16,#1
    54ffff81  b.ne -16 bytes

The selected scalar state is arbitrary u32 register values (generator state, A, B, remaining); multiplier and increment are arbitrary u32 loop-invariant registers. With the Adler constants, the recurrence is the previously measured full-workload's generator and checksum body. No dependency on the synthetic seed or fixed checksum is needed.

## Proven

- Exact decode of all five words into the production architectural model, and present execution of the five-word sequence.
- Exact closed scalar recurrence for every input register state: wrapping MADD, logical shift/add, wrapping second sum, wrapping decrement. This proof is on the existing actual execution function, not a mnemonic-level reimplementation. Separately the Adler.lean bound in the preceding study guarantees that the checksum sums need no wrapping on blocks of at most 5552 unsigned bytes.
- Every other GPR is unchanged, including the invariant multiplier/increment. SP, vector register file, FPCR/FPSR, TLS and exclusive monitor are unchanged. **NZCV is changed** by SUBS, and must be unobserved or accounted for across replacement. The entire byte-addressed data-memory function is exactly unchanged.
- A positive count decreases without wrap, branch returns to the same PC except the last iteration (which exits +20), and the counted induction reaches zero. Zero groups compose as identity, but the source preheader must explicitly skip this do-while hot loop when count=0. A count of zero must never enter the body.
- Inductively the mathematical scalar state after any permitted count is the same repeated recurrence, all memory and nonselected registers are unchanged. A separate theorem lifts each group to the full existing fetched Step.retires relation with exact immutable code fetches, and gives the whole counted trace. The trace exists even with **no data read or write rights whatsoever**; the instruction image is separate. Concrete fetch fixture at 4096, trace instantiation for 5552 and zero counts, exact one-count exit.
- Cold AnTT check 72 declarations admitted, 0 rejected, 0 holes, 1581 kernel items. Three independent instruction mutations are rejected: MADD source register change, NE→EQ branch, register ADD→STR (the memory theorem fails). Mutation script checks real TypeMismatch in the specific theorem, not missing-module/parse failure.

Reproduce: ANTT=/path/to/antt; "$ANTT" check --no-cache src/Lib.antt; python3 mutations.py. The checker must be the repository's existing native build.

## Remaining integration (no claim to have solved it)

The proof is conditional on proven immutable fetched code, correct register preheader mapping, local state identity, no escaping or aliased source places, exact positive count and correct fallback/exit materialization. It does not establish those premises for arbitrary Stage0 MIR or remove any source memory access by itself. The separate pointer-home/ownership work must connect the source loop's locals and continuation to the register-state relation. Existing dynamic source faults and unrelated effects must remain observable; unsupported loops retain the old implementation. The native target is the same five-word Rust loop, not a claim of language-wide parity or speedup beyond Rust. No new Stage0 build was run for this study.
