# Read-only snapshot and typed foreign-C boundary prototype

The Darwin call model currently covers anonymous-zero mmap. Its
MmapOutcome is not a contract for file identity, fd/flags/offset or
immutable file-backed bytes. The next port needs a separate read-only
file-map outcome with a pinned immutable snapshot and explicit failure
and unmap semantics. The Rattle C export proof is not an incoming
foreign implementation proof. Do not expand its claim to arbitrary C,
Metal, or GPU execution.

This prototype models generation-tagged mapping ownership, checked input
extent and disjoint output bounds, a staged four-byte result, and
exactly-once successful unmap. A failed map/call leaves the model unchanged.
The distinct native Darwin C harness maps a private unnamed snapshot
whose only writer was closed, then invokes a separately compiled function
with the permitted scalar signature. A real named map is not immutable
just because it is MAP_PRIVATE or opened read-only; another writer could
change or truncate the backing file. Treat the snapshot conditions and
foreign-function behavior as explicit assumptions, not proved OS facts.

On Mac: the AnTT model passed 22 declarations, no holes. Native ASan/UBSan
passed 52,662 boundary cases, including 6,176 valid calls, no commit on
forced foreign refusal, stale token rejection across remap, logical EOF,
overlap, and exactly-once release. This does not prove the C adapter
matches the model or certify an arbitrary callee.

Run in the checkout with a built AnTT (replace the executable path as needed):

\`\`\`sh
d=rattle/logic/darwin/foreign-weight-prototype
antt/target/release/antt check --no-cache "$d/src/Lib.antt"
out=$(mktemp -d)
xcrun clang -O1 -g -fsanitize=address,undefined -Wall -Wextra -Werror \
  "$d/boundary.c" "$d/foreign.c" -o "$out/boundary"
"$out/boundary"
\`\`\`

The separate checked Darwin ABI shape uses the real x0–x5 layout and requires
a read-only private map of a pinned snapshot, an aligned offset, a matching
fd, 16 KiB page alignment and a fresh address range. It constrains protection
and bytes in the result, frames unrelated memory and permissions, and uses
a failure relation with MAP_FAILED/errno. This is a proposed relation,
not an installed Darwin transition. The abstract host adapter must still
establish descriptor identity, immutable backing, and retirement of
borrowed views before unmap.

The full positive and negative replay is:

\`\`\`sh
ANTT="$PWD/antt/target/release/antt" \
  bash rattle/logic/darwin/foreign-weight-prototype/check.sh "$PWD"
\`\`\`
