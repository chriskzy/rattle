#!/bin/bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
# Exact-MIR opt-in regression; ordinary unsupported export remains refused.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
compiler="$here/../../build.sh"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export RATTLE_COMPOSITIONAL_AFFINE_STUDY=1
bash "$compiler" --object macos "$here/simple1000.rt" "$work/accepted.o"
bash "$compiler" --verify --object macos "$here/simple1000.rt" "$work/accepted.o"
sed 's/i < 1000/i < 1001/' "$here/simple1000.rt" > "$work/count.rt"
sed 's/(x, 3)/(x, 4)/' "$here/simple1000.rt" > "$work/step.rt"
for n in count step; do
  printf 'sentinel' > "$work/$n.o"
  if bash "$compiler" --object macos "$work/$n.rt" "$work/$n.o" > "$work/$n.log" 2>&1; then
    echo "unexpected acceptance: $n" >&2; exit 1
  fi
  grep -q 'unsupported export' "$work/$n.log"
  test "$(cat "$work/$n.o")" = sentinel
done
python3 - "$work/accepted.o" "$work/mutant.o" <<'PY'
from pathlib import Path
import sys
b = Path(sys.argv[1]).read_bytes()
old = bytes.fromhex("00e02e11c0035fd6")
assert b.count(old) == 1
Path(sys.argv[2]).write_bytes(b.replace(old, bytes.fromhex("00e42e11c0035fd6")))
PY
if bash "$compiler" --verify --object macos "$here/simple1000.rt" "$work/mutant.o" > "$work/mutant.log" 2>&1; then
  echo 'unexpected acceptance of mutated object' >&2; exit 1
fi
grep -q 'TypeMismatch: in `compiled`' "$work/mutant.log"
if RATTLE_COMPOSITIONAL_AFFINE_STUDY=0 bash "$compiler" --object macos "$here/simple1000.rt" "$work/default.o" > "$work/default.log" 2>&1; then
  echo 'unexpected default acceptance' >&2; exit 1
fi
grep -q 'unsupported export' "$work/default.log"
test ! -e "$work/default.o"
echo 'exact-MIR opt-in acceptance, source/byte mutations and default refusal passed'
