# Scoped immutable storage pointer forwarding

Historical exact candidate 12008011c6907df1871a6f8905f721378dc744d3
on scoped storage source 0da48a812fcdcbf9d4462445ed1739d801ee649e
(the intervening 097ac9c6d receipt changes no code).

A typed home and fixed aligned with_storage allocation are selected
only with the conservative no-rebinding guard. Unmodelled calls,
bulk/vector operations and witness scopes reject the alias. Actual
Storage.begin obtains the alias fact from the real 64-bit initialization
and the settled machine bytes outside temporary space. The restricted
source prefix executor admits only operand assignment, load and store
whose preparation is formally proved not to change the CPU. Word
substitution preserves exact values and command effects and retains
read/write permissions. Each next fact is maintained only after a
proved disjoint, fixed-frame write; overlapping or unknown effects and
control-flow boundaries fall back to ordinary code, rather than assuming
a pointer fact across them. The compiler does not delete the binding store.
Negative source/command tests reject rebindings, wrong width, unknown and
overlapping writes, and prove cutoff after invalidation.

Cold Control69/0/0 (14,052 checked kernel items), FrameAliases28/0/0
(6,390 checked kernel items). Same historical scalar source/core bytes,
native Entering64/0/0 (signed cache), Image9/0/0 (53,632 cold checked
kernel items), zero skipped/stubs, signed executable and checksum37.
Static hot loop585→563 instructions, memory operations461→439,
four scalar casts unchanged. This is actual emitted load removal.

20 randomized group launches per run at load~17 and~15, same checksum
37 for all six binaries. Incremental scoped-storage parent CPU
78.014→75.063ms, paired−4.05% CI[−4.22,−3.81],19/20 wins; repeat
76.688→73.7965ms, paired−3.94% CI[−4.61,−3.30],20/20 wins.
Wall incremental −4.09%,−3.85%. Across original pre-recursion scalar
baseline combined paired CPU reductions −29.27%,−29.59%; all wins.
Strongest matching Rust NEON CPU2.323ms/2.033ms, scalar Rust
3.086ms/2.769ms; the alias candidate remains roughly 32–36× slower
than optimized Rust NEON on this workload. Do not claim parity or
general whole-program speedup. The Stage0 source-to-MIR boundary
remains marked unproved. Current default broad qualification separate.
