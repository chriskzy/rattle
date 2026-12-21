"""Independent table-path and tiny greedy merge checks, not an AnTT tokenizer proof."""
import bisect
import json
import random
from pathlib import Path

rows = [tuple(r) for r in json.loads(Path(__file__).with_name("table.json").read_text())]
mapping = dict(rows)
assert len(mapping) == len(rows)
assert sorted(mapping.values()) == list(range(len(rows)))
assert all(0 <= key < 2**64 for key in mapping)
assert all(rows[i][0] < rows[i+1][0] for i in range(len(rows) - 1))

def by_chunks(rs, size=64):
    chunks = [rs[i:i+size] for i in range(0, len(rs), size)]
    last = [ch[-1][0] for ch in chunks]
    keys = [[k for k, _ in ch] for ch in chunks]
    def locate(k):
        c = bisect.bisect_left(last, k)
        if c == len(last):
            return None
        i = bisect.bisect_left(keys[c], k)
        return None if i == len(keys[c]) or keys[c][i] != k else chunks[c][i][1]
    return locate

lookup = by_chunks(rows)
rng = random.Random(4096)
queries = [k for k, _ in rows] + [-1, 2**64] + [rng.randrange(2**48) for _ in range(4096)]
assert all(lookup(k) == mapping.get(k) for k in queries)

def pair(l, r):
    return (l << 32) | r

def bpe(ids, get):
    ids = list(ids)
    while len(ids) > 1:
        choices = []
        for i, (l, r) in enumerate(zip(ids, ids[1:])):
            rank = get(pair(l, r))
            if rank is not None:
                choices.append((rank,i))
        if not choices:
            break
        rank, i = min(choices)
        ids[i:i+2] = [256 + rank]
    return ids

sample = {pair(97, 98): 2, pair(98, 99): 0, pair(97, 256): 1, pair(97, 97): 3}
chunked = by_chunks(sorted(sample.items()), size=2)
assert bpe(b"abc", sample.get) == bpe(b"abc", chunked) == [257]
assert bpe(b"aaa", sample.get) == bpe(b"aaa", chunked) == [259, 97]
for _ in range(1000):
    ids = rng.choices(b"abcxy", k=rng.randrange(65))
    assert bpe(ids, sample.get) == bpe(ids, chunked)
print(f"all {len(queries)} lookup queries agree; 1002 synthetic greedy merge cases agree")
