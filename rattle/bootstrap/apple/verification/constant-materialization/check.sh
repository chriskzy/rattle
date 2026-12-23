#!/bin/bash
# SPDX-License-Identifier: Apache-2.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
"$here/../../build.sh" --object macos "$here/masks.rt" "$out/masks.o"
"$here/../../build.sh" --verify --object macos "$here/masks.rt" "$out/masks.o"
python3 "$here/mutate.py" "$out/masks.o" "$out/masks.bad.o"
if "$here/../../build.sh" --verify --object macos "$here/masks.rt" "$out/masks.bad.o" > "$out/bad.log" 2>&1; then
    echo "verifier accepted a changed MOVZ immediate" >&2
    exit 1
fi
echo "changed MOVZ immediate rejected"
xcrun clang -O3 -Wall -Wextra -Werror "$here/bench.c" "$out/masks.o" -o "$out/runner"
"$out/runner"
if [ "${1:-}" = --bench ]; then "$out/runner" --bench; fi
otool -tvV "$out/masks.o"
"$here/../../build.sh" macos "$here/framed.rt" "$out/framed"
python3 - "$out/framed" <<'CHECK'
import subprocess
import sys

p = subprocess.Popen([sys.argv[1]])
status = p.wait()
expected = ((p.pid ^ 0xf00d0000) >> 16) & 255
if status != expected:
    raise SystemExit(f"framed constant check: {status=} {expected=}")
print("framed getpid shifted MOVZ: correct exit byte")
CHECK
