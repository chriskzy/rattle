#!/bin/bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
# The opt-in path checks generated whole-MIR and exact-object certificates.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
compiler="$here/../../build.sh"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export RATTLE_COMPOSITIONAL_AFFINE_STUDY=1
build_case() {
  local src="$1" image="$2" delta="$3"
  bash "$compiler" --object macos "$src" "$image" > "$image.log" 2>&1
  grep -q 'exact MIR match' "$image.log"
  python3 - "$image" "$delta" <<'PY'
from pathlib import Path
import struct
import sys
b = Path(sys.argv[1]).read_bytes()
expected = struct.pack("<II", 0x11000000 + int(sys.argv[2])*1024, 0xD65F03C0)
assert b.count(expected) == 1
PY
  xcrun clang -O3 -DDELTA="$delta" "$here/bench.c" "$image" -o "$image-bench"
  "$image-bench" 1000
}
build_case "$here/simple1000.rt" "$work/accepted.o" 3000
bash "$compiler" --verify --object macos "$here/simple1000.rt" "$work/accepted.o"
sed 's/i < 1000/i < 210/;s/(x, 3)/(x, 5)/;s/i = i + 1/i = i + 3/' "$here/simple1000.rt" > "$work/stride3.rt"
sed 's/i < 1000/i < 1200/;s/(x, 3)/(x, 4)/;s/i = i + 1/i = i + 2/' "$here/simple1000.rt" > "$work/stride2.rt"
build_case "$work/stride3.rt" "$work/stride3.o" 350
build_case "$work/stride2.rt" "$work/stride2.o" 2400

# Source mutations that cannot be expressed by this recurrence or its
# conservative one-ADD domain must refuse without overwriting output.
sed 's/i < 210/i < 211/' "$work/stride3.rt" > "$work/nondivisible.rt"
sed 's/(x, 3)/(x, 5)/' "$here/simple1000.rt" > "$work/large_delta.rt"
sed 's/^    x$/    core::intrinsics::wrapping_add::<u32>(x, 1)/' "$here/simple1000.rt" > "$work/altered_return.rt"
for n in nondivisible large_delta altered_return; do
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
echo 'parameterized whole-MIR acceptance, source/byte mutations and default refusal passed'
