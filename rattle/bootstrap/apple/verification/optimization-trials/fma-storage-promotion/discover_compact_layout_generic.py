# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Generate an injective, type-preserving exact live-local renaming witness."""
from pathlib import Path
import re,sys,json
ROOT = Path(sys.argv[1]).resolve()
body = (ROOT/'src/Swept.antt').read_text().split('swept ctx = record (propagated ctx) {body = ',1)[1].split('\nabbrev pub dead',1)[0].strip()[:-1]
types = (ROOT/'src/Source.antt').read_text().split('variables = ',1)[1].split('; body = ',1)[0].strip().split(' ∷ ')
assert types.pop()=='[]'
storage_types={'binary32':'M.float binary32','binary64':'M.float binary64',
               'f32_kind':'M.float binary32','f64_kind':'M.float binary64',
               'u32_kind':'M.int M.u32','u64_kind':'M.int M.u64'}
types += [storage_types[f] for f in re.findall(r'format = ([a-z0-9_]+)',(ROOT/'src/Layout.antt').read_text().split('abbrev pub more',1)[0])]

used=sorted(set(map(int,re.findall(r'\bM\.(?:assign|copy|with_storage) (\d+)\b',body))))
assert max(used)<len(types)
entries=[f'record {{old = {x}; new = {i}; ty = {types[x]}}}' for i,x in enumerate(used)]
chunks=[entries[i:i+24] for i in range(0,len(entries),24)]
out="""-- SPDX-License-Identifier: LicenseRef-MITNC-1.0
from Prim.Native.Nat use ℕ
from FmaGenericPromotion.Source use types
from FmaGenericPromotion.Layout use more
from RattleDenotation.Context use Context
from RattleIeee.Float use binary32,binary64
from RattleLanguage.Syntax use Local, Ty
from RattleLanguage.Options use bind, find
from RattleLanguage.Proofs.Options use All, bind_found, find_found
from native.Bool use eqb
from native.List use get_elem?, get_or
from std.List use List, [], map, ◌++◌, ◌∷◌
from std.Option use Option, some
from std.Path use refl, ◌≡◌
use RattleLanguage.Syntax as M

pub record Entry : Type 0 where
  pub old : ℕ
  pub new : ℕ
  pub ty : Ty

"""
for i,chunk in enumerate(chunks):
    out+=f"abbrev chunk{i} : List Entry\nchunk{i} = [ "+",\n  ".join(chunk)+" ]\n\n"
out+="abbrev entries : List Entry\nentries = "+" ++ ".join(f"chunk{i}" for i in range(len(chunks)))+"\n\n"
out+="""
abbrev pub compact_types : List Ty
compact_types = map (λ e. e.ty) entries

abbrev pub rename : Local → Option Local
rename x = bind (find (λ e. eqb x e.old) entries) λ e. some e.new

abbrev pub old_of : Local → Local
old_of y = get_or (map (λ e. e.old) entries) y 0

abbrev Good : Entry → Type 0
Good e = (get_elem? (types ++ more) e.old ≡ some e.ty)
    × (get_elem? compact_types e.new ≡ some e.ty)
    × (old_of e.new ≡ e.old)

all_append : {A : Type 0} (P : A → Type 0) (a b : List A)
    → All P a → All P b → All P (a ++ b)
all_append P [] b _ right = right
all_append P (x ∷ xs) b (own,rest) right = (own, all_append P xs b rest right)

"""
for i,chunk in enumerate(chunks):
    out+=f"good{i} : All Good chunk{i}\ngood{i} = "+'((refl,refl,refl),\n  '*len(chunk)+'tt'+')'*len(chunk)+'\n\n'
proof=f"good{len(chunks)-1}"
for i in range(len(chunks)-2,-1,-1):
    proof=f"(all_append Good chunk{i} ("+" ++ ".join(f"chunk{j}" for j in range(i+1,len(chunks)))+f") good{i} {proof})"
out+=f"all_good : All Good entries\nall_good = {proof}\n\n"
out+="""
pub mapped : (x y : Local) → rename x ≡ some y
    → (t : Ty) × (get_elem? (types ++ more) x ≡ some t)
      × (get_elem? compact_types y ≡ some t) × (old_of y ≡ x)
mapped x y found =
  let test = λ (e : Entry). eqb x e.old in
  let (e, hit, same) = bind_found (find test entries) (λ e. some e.new) found in
  let ((original, compact, inverse), eq) = find_found Good test entries e all_good hit in
  let old : x ≡ e.old = grind_qf only eq in
  let new : y ≡ e.new = grind_qf only same in
  rw (old,new) (e.ty,original,compact,inverse)
"""
(ROOT/'src/CompactLayout.antt').write_text(out)

(ROOT/"compact-receipt.json").write_text(json.dumps({"old":len(types),"new":len(used),"removed":len(types)-len(used)},indent=2)+"\n")
