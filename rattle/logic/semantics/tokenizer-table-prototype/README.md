# Representative BPE rank-table proof at the default AnTT cap

This is a standalone benchmark, not a change to the AnTT limit or to an
existing Rattle tokenizer. The pinned checkout does not expose a BPE table
validator. Model range: nonempty dense rank table, 32-bit left/right token
IDs encoded as a 64-bit ordered key, stable rank associated with each key.
It is not a proof of merge preprocessing, Unicode encoding, token ID
allocation, end-to-end tokenization, or arbitrary sparse rank formats.

Build/use AnTT from the checkout; configure antt-project.json std and native
mounts to point to its antt/lib and antt/lib/native. Run
`ANTT=/absolute/path/to/antt bash run.sh`. The same synthetic 32,768 rows
feed all three AnTT variants. The proof cap is 50,000,000 per task.
No holes, new axioms, interface trust, or cap override. This project uses
AnTT's native natural-number arithmetic as an existing trust assumption.

Each Certificate proves its summary from its exact rows. The summarizer
checks strict increasing keys, fits-u64 key, rank bound, non-overlapping
rank bits; the root uses those dependent certificates, not unauthenticated
summaries. Cross-chunk strict boundary order and disjoint masks, expected
row count, and dense mask through rank N−1 retain the full constraints.
Reject a fabricated summary and malformed ownership/order across chunks.
Embedding the existing checked rows as the authoritative table means
there is no independently editable ‘unchecked’ search table in the model.
A real integration must build search storage from those rows, or prove a
secondary layout matches them. Do not claim identity to a separately
supplied tokenizer just because a table is valid.

| Kernel report from M4 Max | Result | Total steps observed | Largest task |
|---|---|---:|---:|
| Single certificate, same mask scan | Limit hit | 50,000,000 then stopped | 50,000,000 |
| Pairwise rank reference | Limit hit | 50,000,000 then stopped | 50,000,000 |
| 512 leaves × 64 plus aggregate | Accepted, no holes | 46,537,412 | 929,846 |

Chunking reduces per-task work and peak memory, not necessarily total
work at small sizes. The 4,096-row direct mask scan admitted at 921,986
largest steps (925,500 total), and chunked used 889,811 total. Every proof
still runs. A larger vocabulary should measure build-resource growth and
may need hierarchical summaries or a checked rank-index representation
instead of large global bit masks in every summary. Keep the same cap.

AnTT checked positive and fail-closed table cases and refused the forged
certificate. The separate Python dictionary-vs-shards and greedy merge
tests check executable behavior on fixtures; they are not formal proofs
of a Rattle tokenizer runtime.
