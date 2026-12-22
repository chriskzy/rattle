#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Check the actual packed MIR schema/parser in a scratch library assembled
# from the repository's generated stand-ins. No self-hosted compiler needed.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
r=$(git -C "$here" rev-parse --show-toplevel)/rattle
test -x "${ANTT:?set ANTT to the checker executable}"
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
mkdir -p "$d/src/mir" "$d/src/base/crate" "$d/src/base/specs" "$d/src/core/crate"
cp -R "$r/compiler/mir/specs" "$d/src/mir/specs"
cp "$r/bootstrap/recheck/types/mir-types.antt" "$d/src/mir/types.antt"
printf 'pub mod mir\npub mod base\npub mod core\n' > "$d/src/Lib.antt"
printf 'pub mod specs\npub mod types\n' > "$d/src/mir/Lib.antt"
for c in base core; do
  cp "$r/bootstrap/recheck/types/$c-crate-declarations.antt" "$d/src/$c/crate/declarations.antt"
  printf 'pub mod declarations\n' > "$d/src/$c/crate/Lib.antt"
  printf 'pub mod crate\n' > "$d/src/$c/Lib.antt"
done
cp "$r/compiler/base/specs/Text.antt" "$d/src/base/specs/Text.antt"
printf 'pub mod Text\n' > "$d/src/base/specs/Lib.antt"
printf 'pub mod specs\n' >> "$d/src/base/Lib.antt"
cp "$r/bootstrap/recheck/types/core-types.antt" "$d/src/core/types.antt"
printf 'pub mod types\n' >> "$d/src/core/Lib.antt"
cp "$r/compiler/mir/tests/specs/Types/FileMapRequest.antt" "$d/src/mir/specs/FileMapRequest.antt"
printf 'pub mod FileMapRequest\n' >> "$d/src/mir/specs/Lib.antt"
python3 - "$r" "$d" <<'PY'
import json,pathlib,sys
r,d=map(pathlib.Path,sys.argv[1:])
paths={
 "RattleLanguage":"logic/semantics/language","RattleIeee":"logic/semantics/ieee",
 "RattleIntegers":"logic/semantics/integers","native":"antt/lib/native",
 "std":"antt/lib","text":"antt/lib/native-text","RattleGenerated":"logic/generated",
 "RattleLemmas":"compiler/lemmas",
}
(d/"antt-project.json").write_text(json.dumps({
 "name":"Rattle","mounts":{k:str(r/v) for k,v in paths.items()},
 "native-extensions":["nat","char","string"],
}))
PY
"$ANTT" check --no-cache "$d/src/mir/specs/Meaning.antt"
"$ANTT" check --no-cache "$d/src/mir/specs/Internal/Grammar.antt"
"$ANTT" check --no-cache "$d/src/mir/specs/FileMapRequest.antt"
