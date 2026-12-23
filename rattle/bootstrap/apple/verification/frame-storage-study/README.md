# Fixed-frame storage-pointer setup

Isolated revision 0da48a812fcdcbf9d4462445ed1739d801ee649e on
recursive candidate db4664c4a52ad12856d8e7181799351e6d46066c.
Ordinary with_storage changes logical scope but retains the exact
activation stack pointer invariant. Select frame-aware lowering for
its pointer-home write and execute the same abstract operations with
the existing proved frame-aware command theorem. Entry/call lowering
is unchanged. Cold Control admitted 66 declarations, zero rejects or
holes; 13,958 checked kernel items. Native scalar source proof Entering
64 (signed cache), Image 9 (cold 53,538 checked kernel items), no
skipped/stubs, signed checksum 37.

Against exact recursive source, hot-loop static instructions 640→585,
FP address subtractions 137→82, memory ops unchanged 461.
20 randomized group launches per repetition at quiet load ~10:
paired CPU −1.15% (95% CI −1.48% to −0.63%); repeat −1.28%
(−2.03% to −0.79%); 17/20 and 18/20 wins. Wall −1.04%/−1.20%.
Against original pre-recursive baseline, combined CPU −26.12%/−26.45%
but do not add percentage changes from different runs. These are one
historical matched scalar fixture; broad current-source qualification
is still needed before default promotion. The earlier isolated
store/reload microblock 629c15d7e produced exactly the same scalar
binary as its parent with the command-local selector, so it is not
included here.
