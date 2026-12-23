# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Produce exact identity-renaming copy/join witness for AllWhole source."""
from pathlib import Path
import re,sys,json
from collections import Counter
ROOT=Path(sys.argv[1]).resolve()
body=(ROOT/"src/Promotion.antt").read_text().split("new_body ctx = ",1)[1].split("\npub actual_whole_promotes",1)[0].strip()
def balanced(s, start, opening="(", closing=")"):
    level = 0
    for j in range(start, len(s)):
        level += (s[j] == opening) - (s[j] == closing)
        if level == 0:
            return s[start:j+1]
    raise ValueError("unbalanced expression")

def parts(s):
    assert s[0] == "(" and s[-1] == ")"
    out = []
    i = 1
    while i < len(s)-1:
        if s[i].isspace():
            i += 1
            continue
        if s[i] == "(":
            item = balanced(s,i); i += len(item)
        else:
            j=i
            while j<len(s)-1 and not s[j].isspace():
                j+=1
            item=s[i:j]; i=j
        out.append(item)
    return out


reads=Counter(int(x) for x in re.findall(r"\bM.copy (\d+)\b",body))
assigns=Counter(int(x) for x in re.findall(r"\(M.assign (\d+) ",body))
dead=set()
def sameop(op):
    t=parts(op)
    if t[0]=="M.copy":
        assert int(t[1]) not in dead,op
        return "(same_copy refl)"
    assert t[0]=="M.constant",op
    return "(same_constant refl)"
def sameplace(place):
    t=parts(place)
    if t[0]=="M.deref":return f"(same_deref {sameop(t[1])} refl)"
    if t[0]=="M.field_of":return f"(same_field {sameplace(t[1])})"
    if t[0]=="M.element_of":return f"(same_element {sameplace(t[1])} {sameop(t[2])})"
    raise ValueError(t[0])
def samevalue(value):
    t=parts(value); tag=t[0]
    if tag=="M.operand":return f"(same_operand {sameop(t[1])})"
    if tag=="M.load":return f"(same_load {sameplace(t[1])})"
    if tag=="M.binary":return f"(same_binary refl {sameop(t[3])} {sameop(t[4])})"
    if tag=="M.mul_add":return f"(same_mul_add refl {sameop(t[3])} {sameop(t[4])} {sameop(t[5])})"
    if tag in ["M.bit_cast","M.truncating_cast","M.cast","M.saturating_cast"]:return f"(same_{tag[2:]} refl refl {sameop(t[3])})"
    if tag=="M.rounding_cast":return f"(same_rounding_cast refl refl {sameop(t[4])})"
    if tag=="M.unary":return f"(same_unary refl {sameop(t[3])})"
    if tag=="M.intrinsic":
        assert parts(t[1])[0]=="M.black_box"
        ts=parts(t[2]); assert ts[-2:]==["∷","[]"],ts
        arg="("+" ".join(ts[:-2])+")"
        return f"(same_intrinsic (same_black_box refl) (next_pair {sameop(arg)} no_pairs))"
    raise ValueError(value[:100])
def seq(a,b):return f"(M.seq {a} {b})"
# Plan pairs first, then prove all reads of every dead temporary are absent.
def transform(body, depth=0, prove=False):
    if body=="M.skip":return body,"copy_nothing"
    tag,stmt,rest=parts(body);assert tag=="M.seq"
    if stmt=="M.unreachable":
        st=["M.unreachable"]
    else:st=parts(stmt)
    tag=st[0]
    if tag=="M.assign" and rest!="M.skip":
        _,s2,r2=parts(rest)
        a=int(st[1])
        if s2.startswith("(M.assign ") and reads[a]==assigns[a]==1:
            t=parts(s2)
            if t[2]==f"(M.operand (M.copy {a}))" and int(t[1])!=a:
                if not prove: dead.add(a)
                else: assert a in dead
                nr,pr=transform(r2,depth,prove)
                value=f"(M.assign {t[1]} {st[2]})"
                proof=f"(join_assignment (refl,refl) refl refl {samevalue(st[2])} {pr})" if prove else ""
                return seq(value,nr),proof
    nr,pr=transform(rest,depth,prove)
    ns=stmt; sp=""
    if tag=="M.with_storage":
        ni,pi=transform(st[3],depth,prove)
        ns=f"(M.with_storage {st[1]} {st[2]} {ni})"
        sp=f"(copy_with_storage refl refl {pi})"
    elif tag in ["M.block","M.loop"]:
        ni,pi=transform(st[1],depth+1,prove)
        ns=f"({tag} {ni})";sp=f"(copy_{tag[2:]} {pi})"
    elif tag=="M.cond":
        a,pa=transform(st[2],depth,prove);b,pb=transform(st[3],depth,prove)
        ns=f"(M.cond {st[1]} {a} {b})"
        if prove:sp=f"(copy_cond {sameop(st[1])} {pa} {pb})"
    elif tag=="M.assign":
        if prove:sp=f"(copy_assign refl {samevalue(st[2])})"
    elif tag=="M.store":
        if prove:sp=f"(copy_store {sameplace(st[1])} {sameop(st[2])})"
    elif tag=="M.exit":sp="(copy_exit omega)"
    elif tag=="M.return":
        if prove:sp=f"(copy_return refl {sameop(st[1])})"
    elif tag=="M.unreachable":sp="copy_unreachable"
    else:raise ValueError(tag)
    return seq(ns,nr),f"(copy_next (refl,refl) {sp} {pr})" if prove else ""
transform(body)
new,proof=transform(body,prove=True)
print("joined",len(dead),sorted(dead))
proof=proof.replace("(copy_next","\n    (copy_next").replace("(join_assignment","\n    (join_assignment")
locals="[ "+", ".join(map(str,sorted(dead)))+" ]" if dead else "[]"
header="""-- SPDX-License-Identifier: LicenseRef-MITNC-1.0
from FmaGenericPromotion.Source use old
from FmaGenericPromotion.Promotion use new_body
from FmaGenericPromotion.Layout use more
from Prim.Native.Nat use ℕ
from RattleDenotation.Context use Context
from RattleIeee.Float use binary32, binary64
from RattleDenotation.Program use Program
from RattleLanguage.Syntax use Function, Local, local_types
from RattleMirOptimizer.Operands use with_body
from RattleMirOptimizer.Copying use Host, Guest, CopiesAt, Copies, Starts, IsPlaced, host_of, guest_of, to_caller, copy_nothing, copy_next, join_assignment, copy_assign, copy_store, copy_with_storage, copy_block, copy_loop, copy_cond, copy_exit, copy_return, copy_unreachable
from RattleMirOptimizer.Matching use same_operand, same_load, same_deref, same_field, same_element, same_binary, same_mul_add, same_bit_cast, same_truncating_cast, same_cast, same_saturating_cast, same_rounding_cast, same_unary, same_intrinsic, same_black_box, next_pair, no_pairs
from RattleMirOptimizer.Renaming use same_copy, same_constant
from RattleLanguage.Options use any
from native.Bool use eqb
from std.List use [], ◌∷◌
from std.Option use none, some
from std.Path use refl, ◌≡◌
use RattleLanguage.Syntax as M

"""
output=header+f"""abbrev pub promoted : Context → Function
promoted ctx = with_body old more (new_body ctx)

abbrev pub joined : Context → Function
joined ctx = record (promoted ctx) {{body = {new}}}

abbrev pub dead : Local → std.Bool.Bool
dead x = any (eqb x) {locals}

mod _ (ctx : Context) (program : Program) (same_declarations : program.declarations ≡ ctx.declarations) where
  abbrev host : Host
  host = host_of program (λ _. none) (joined ctx) ctx.environment
  abbrev guest : Guest
  guest = guest_of (promoted ctx) ctx.environment (λ x. some x) dead 0 to_caller

  pub all_copies : Copies host guest 0 (promoted ctx).body (joined ctx).body
  all_copies = {proof}

  pub placed : IsPlaced host guest
  placed = record {{
    in_range = λ x y _. omega;
    apart = λ x z y a b. grind_qf only (a,b);
    typed = λ x y _ same. let eq : x ≡ y = grind_qf only same in rw eq refl;
  }}

  pub copies : Starts program.declarations (promoted ctx) [] ctx.environment
    → Starts program.declarations (joined ctx) [] ctx.environment
    → CopiesAt program (λ _. none) (promoted ctx) [] (joined ctx) []
  copies starts_old starts_new = record {{
    old_terms = ctx.environment;
    new_terms = ctx.environment;
    local = λ x. some x;
    is_dead = dead;
    old_starts = starts_old;
    new_starts = starts_new;
    keeps_parameters = λ _ _. refl;
    parts = (no_pairs, refl, placed, all_copies);
  }}
"""
(ROOT/"src/Joined.antt").write_text("\n".join(line.rstrip() for line in output.splitlines())+"\n")

(ROOT/"join-receipt.json").write_text(json.dumps({"status":"candidate","joined_count":len(dead),"joined_locals":sorted(dead)},indent=2)+"\n")
