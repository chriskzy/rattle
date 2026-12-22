#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd);root=$(git -C "$here" rev-parse --show-toplevel)
: "${ANTT:?Path to built AnTT checker}"
out=$(mktemp -d);trap 'rm -rf "$out"' EXIT
python3 - "$root/rattle" "$here/Receipt.antt" "$out" <<'PY'
import pathlib,json,sys
r,s,out=map(pathlib.Path,sys.argv[1:]);p=r/'compiler/backend/refinement/darwin'
meta=json.loads((p/'antt-project.json').read_text());meta['name']='FrozenReceiptStudy';meta['mounts']={k:str((p/v).resolve()) for k,v in meta['mounts'].items()};meta['mounts']['RattleDarwinProcess']=str(p)
raw=s.read_text()
mutations={
 'exclusive':('exclusive && fresh &&','true && fresh &&'),
 'wrong-prefix':('eqb x (d.contents start) && ltb x 256','ltb x 256'),
 'parent-mode':('eqb checked.mode 0x41c0','true'),
 'close-fd':('eqb fd f.writer | _ ↦ false','true | _ ↦ false'),
 'unlink-name':('elim ex.request.sent [ [ xs ] ↦ same_bytes xs private_name | _ ↦ false ]\n        | _ ↦ false','true\n        | _ ↦ false'),
 'final-links':('eqb st.mode 0x8100 && eqb st.links links','eqb st.mode 0x8100 && true'),
 'readonly':('(eqb (flags % 4) 0)','true'),
 'final-identity':('exclusive_still && same_identity f.st last','exclusive_still && true'),
}
for k,src in [('control',raw)]+[(k,raw.replace(a,b,1)) for k,(a,b) in mutations.items()]:
 assert k=='control' or src!=raw;q=out/k;(q/'src').mkdir(parents=True)
 (q/'src/Lib.antt').write_text(src);(q/'antt-project.json').write_text(json.dumps(meta))
PY
"$ANTT" check --no-cache "$out/control/src/Lib.antt"
for pair in exclusive:unprivate_create_refused wrong-prefix:wrong_exchange_byte parent-mode:wrong_parent_mode_refused close-fd:wrong_close_fd_refused unlink-name:wrong_unlink_path_refused final-links:named_file_pin_refused readonly:bad_reader_access_refused final-identity:changed_identity_pin_refused;do
 name=${pair%:*};theorem=${pair#*:}
 if "$ANTT" check --no-cache "$out/$name/src/Lib.antt" > "$out/$name/log" 2>&1;then echo "Accepted unexpected $name" >&2;exit 1;fi
 grep -q "TypeMismatch: in \`$theorem\`" "$out/$name/log";echo "Rejected $name at $theorem."
done
if [[ $(uname -s) == Darwin && $(uname -m) == arm64 ]];then
  mkdir -p "$out/native/src";cp "$out/control/antt-project.json" "$out/native/antt-project.json"
  clang -std=c11 -O2 -Wall -Wextra "$here/capture.c" -o "$out/native/capture"
  (cd "$out/native"; ./capture > actual.log)
  python3 "$here/generate-native-proof.py" "$here/Receipt.antt" "$out/native/actual.log" "$out/native/src/Lib.antt"
  "$ANTT" check --no-cache "$out/native/src/Lib.antt"
  echo "Actual native stat/descriptor receipt and exact readback validated. Raw temporary host metadata removed."
fi
