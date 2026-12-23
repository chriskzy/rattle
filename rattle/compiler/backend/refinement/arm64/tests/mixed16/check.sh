#!/bin/bash
# SPDX-License-Identifier: Apache-2.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
testdir=$here/..
antt=${ANTT:-"$root/antt/target/release/antt"}
obj=$(mktemp -d)
trap 'rm -rf "$obj"' EXIT
mkdir "$obj/src"
python3 - "$testdir" "$obj" <<'PROJECT'
import json, pathlib, sys
source, scratch = map(pathlib.Path, sys.argv[1:])
project = json.loads((source / "antt-project.json").read_text())
project["name"] = "RattleMixed16Hardware"
project["mounts"] = {name: str((source / rel).resolve()) for name, rel in project["mounts"].items()}
(scratch / "antt-project.json").write_text(json.dumps(project))
PROJECT
mod="$obj/src/Lib"
xcrun clang -O2 -mcpu=apple-m4 -Wall -Wextra -Werror "$here/hardware.c" -o "$obj/hardware"
"$obj/hardware" > "$mod.antt"
"$antt" check --no-cache "$mod.antt"
"$obj/hardware" --mutate > "$mod.antt"
if "$antt" check --no-cache "$mod.antt" > "$obj/mutation.log" 2>&1; then
    echo "Incorrect high-lane result accepted" >&2
    exit 1
fi
if ! grep -q "hardware_0_1" "$obj/mutation.log"; then cat "$obj/mutation.log" >&2; exit 1; fi
echo "Incorrect high-lane result rejected."

cp "$here/tile.antt" "$mod.antt"
"$antt" check --no-cache "$mod.antt"
"$antt" nf --no-cache "$mod.antt" words > "$obj/words.txt"
"$antt" nf --no-cache "$mod.antt" box_words > "$obj/box_words.txt"
python3 - "$obj" <<'TILE'
import pathlib, re, sys
d = pathlib.Path(sys.argv[1])
sections = []
for name, count, symbol in (("words", 34, "rattle_mixed16_tile"), ("box_words", 12, "rattle_box32")):
    parts = [x.strip() for x in (d / f"{name}.txt").read_text().strip().split("∷")]
    if parts[-1] != "[]" or len(parts) != count + 1 or not all(re.fullmatch(r"[0-9]+", x) and 0 < int(x) < 2**32 for x in parts[:-1]):
        raise SystemExit(f"unexpected normal form: {name}")
    sections.append(f".text\n.p2align 2\n.globl _{symbol}\n_{symbol}:\n"
                    + "".join(f".long {x}\n" for x in parts[:-1]))
(d / "tile.S").write_text("".join(sections))
TILE
xcrun clang -mcpu=apple-m4 -c "$obj/tile.S" -o "$obj/tile.o"
xcrun clang -O2 -mcpu=apple-m4 -ffp-contract=off -Wall -Wextra -Werror "$here/tile_test.c" "$obj/tile.o" -o "$obj/tile-check"
"$obj/tile-check"

ANTT="$antt" "$root/rattle/bootstrap/apple/build.sh" --object macos "$here/widening/split.rt" "$obj/widen.o"
xcrun clang -O2 -Wall -Wextra -Werror "$here/widening/oracle.c" "$here/widening/split-dispatch.c" "$obj/widen.o" -o "$obj/widen"
"$obj/widen"
