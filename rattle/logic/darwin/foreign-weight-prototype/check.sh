#!/bin/bash
# SPDX-License-Identifier: Apache-2.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "${1:?usage: bash check.sh RATTLE_CHECKOUT}" && pwd)
antt=${ANTT:-"$root/antt/target/release/antt"}
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
"$antt" check --no-cache "$here/src/Lib.antt"
"$antt" check --no-cache "$here/src/DarwinShape.antt"
flags=(-std=c11 -Wall -Wextra -Werror -O2 -fsanitize=undefined,address)
xcrun clang "${flags[@]}" "$here/boundary.c" "$here/foreign.c" -o "$out/boundary"
"$out/boundary"
# Write to caller output even on a foreign refusal: must fail the sentinel check.
sed 's/if(foreign_sum(s->base+off,n,\&stage,refuse))return 0;/if(foreign_sum(s->base+off,n,\&stage,refuse)){memcpy(output,\&stage,sizeof stage);return 0;}/' \
 "$here/boundary.c" > "$out/failed-mutant.c"
# Accept an old generation in the dispatch check: must fail first unauthorized fixture.
sed 's/||token!=s->generation||n==0/|| (token==UINT64_MAX) ||n==0/' \
 "$here/boundary.c" > "$out/token-mutant.c"
for m in failed token; do
    if cmp -s "$here/boundary.c" "$out/$m-mutant.c"; then
        echo "mutation missing: $m" >&2
        exit 1
    fi
    xcrun clang "${flags[@]}" "$out/$m-mutant.c" "$here/foreign.c" -o "$out/$m-mutant"
    if "$out/$m-mutant" > "$out/mutant.log" 2>&1; then
        echo "incorrect mutant accepted: $m" >&2
        exit 1
    fi
    if ! grep -q '^FAIL line' "$out/mutant.log"; then cat "$out/mutant.log" >&2; exit 1; fi
    echo "Rejected $m mutant."
done
