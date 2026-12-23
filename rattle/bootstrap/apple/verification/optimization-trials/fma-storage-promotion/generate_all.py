# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Generate a proof certificate from the exact Stage0 source fixture MIR.

This is a fail-closed experimental offline certificate generator, not an
automatic Stage0 transformation. AnTT checks the output; output is never
used as compiler input by this script.
"""
from pathlib import Path
import hashlib
import sys

ROOT = Path(__file__).resolve().parent
EXPECTED = "6f2fe10ebffc10d9435c0213fafa8f72af41d318b3c37a6ac5ff0b9307c6e93b"
raw = Path(sys.argv[1]).read_text()
assert hashlib.sha256(raw.encode()).hexdigest() == EXPECTED, "unexpected original MIR snapshot"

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

func_start=raw.index("record {generics",raw.index("RattleReference.Encoding.BuiltIn.of_code 126"))
func="record "+balanced(raw,func_start+len("record "),"{","}")
locs=func.split("variables = ",1)[1].split("; body = ",1)[0]
assert len(locs.split(" ∷ "))-1 == 490
oldbody=func.split("; body = ",1)[1][:-1].strip()
if not oldbody.startswith("("): oldbody="("+oldbody+")"
# All scalar nonescaping storage candidates in this exact source.
selected=[9, 8, 19, 18, 32, 31, 26, 24, 22, 45, 44, 39, 37, 35, 49, 65, 87, 86, 97, 96, 110, 109, 104, 102, 100, 123, 122, 117, 115, 113, 127, 143, 221, 220, 235, 234, 249, 248, 262, 261, 256, 254, 252, 275, 274, 269, 267, 265, 278, 285, 322, 321, 333, 332, 344, 343, 357, 356, 351, 349, 347, 370, 369, 364, 362, 360, 373, 380]
formats={9: 'binary32', 8: 'binary32', 19: 'binary32', 18: 'binary32', 32: 'binary32', 31: 'binary32', 26: 'binary32', 24: 'binary32', 22: 'binary32', 45: 'binary32', 44: 'binary32', 39: 'binary32', 37: 'binary32', 35: 'binary32', 49: 'binary32', 65: 'binary32', 87: 'binary64', 86: 'binary64', 97: 'binary64', 96: 'binary64', 110: 'binary64', 109: 'binary64', 104: 'binary64', 102: 'binary64', 100: 'binary64', 123: 'binary64', 122: 'binary64', 117: 'binary64', 115: 'binary64', 113: 'binary64', 127: 'binary64', 143: 'binary64', 221: 'binary32', 220: 'binary32', 235: 'binary32', 234: 'binary32', 249: 'binary32', 248: 'binary32', 262: 'binary32', 261: 'binary32', 256: 'binary32', 254: 'binary32', 252: 'binary32', 275: 'binary32', 274: 'binary32', 269: 'binary32', 267: 'binary32', 265: 'binary32', 278: 'binary32', 285: 'binary32', 322: 'binary64', 321: 'binary64', 333: 'binary64', 332: 'binary64', 344: 'binary64', 343: 'binary64', 357: 'binary64', 356: 'binary64', 351: 'binary64', 349: 'binary64', 347: 'binary64', 370: 'binary64', 369: 'binary64', 364: 'binary64', 362: 'binary64', 360: 'binary64', 373: 'binary64', 380: 'binary64'}
indices={p:i+490 for i,p in enumerate(selected)}
seen=set()
def transform(body, depth=0, active=()):
    if body == "M.skip":return body,"(at_end _ nothing)"
    head, stmt, rest=parts(body);assert head=="M.seq"
    if stmt=="M.unreachable":return body,f"(same_final _ _ _ {stmt} {rest} {rest} refl)"
    st=parts(stmt);tag=st[0]
    if tag in ("M.return","M.abort"):return body,f"(same_final _ _ _ {stmt} {rest} {rest} refl)"
    if tag=="M.exit":return body,f"(same_exit _ _ _ {st[1]} {rest} {rest} (λ _ _ _ p. p))"
    def seq(x,y):return f"(M.seq {x} {y})"
    nr,pr=transform(rest,depth,active)
    if tag=="M.with_storage":
        ptr,ty,inner=st[1:];p=int(ptr)
        if p in selected:
            assert p not in seen and ty==f"(M.float {formats[p]})"
            seen.add(p)
            ni,pi=transform(inner,depth,(p,)+active)
            slot=f"(slot {formats[p]} {indices[p]})"
            return seq(f"(M.with_storage {ptr} {ty} {ni})",nr), f"(promoting {{inner = nothing}} {{first = {ni}}} {ptr} {ty} {slot} M.skip refl (inl refl) refl (inl (blank_none ctx {formats[p]},refl)) {pi} {pr})"
        ni,pi=transform(inner,depth,active)
        return seq(f"(M.with_storage {ptr} {ty} {ni})",nr),f"(same_storage {{inner = nothing}} {ptr} {ty} refl {pi} {pr})"
    if tag=="M.block":
        ni,pi=transform(st[1],depth+1,active)
        return seq(f"(M.block {ni})",nr),f"(same_block {{joined = nothing}} {pi} {pr})"
    if tag=="M.loop":
        ni,pi=transform(st[1],depth+1,active)
        return seq(f"(M.loop {ni})",rest),f"(same_loop {rest} {rest} nothing {pi})"
    if tag=="M.cond":
        na,pa=transform(st[2],depth,active);nb,pb=transform(st[3],depth,active)
        result=nr if na==nb=="M.skip" else seq(f"(M.cond {st[1]} {na} {nb})",nr)
        return result,f"(same_cond {{joined = nothing}} {st[1]} refl {pa} {pb} {pr})"
    def ptr_of(place):
        if not place.startswith("(M.deref "):return None
        _,op,ty=parts(place)
        if not op.startswith("(M.copy "):return None
        p=int(parts(op)[1]);return p if p in selected and ty==f"(M.float {formats[p]})" else None
    if tag=="M.store":
        p=ptr_of(st[1])
        if p is not None:
            slot=f"(slot {formats[p]} {indices[p]})";ty=f"(M.float {formats[p]})";pos=active.index(p)
            a=f"(M.assign {indices[p]} (M.operand {st[2]}))"
            return seq(a,nr),f"(storing {st[2]} (M.seq {a} M.skip) refl (the_storage {ty} {slot} {pos} refl refl refl) tt refl {pr} refl)"
    if tag=="M.assign" and st[2].startswith("(M.load "):
        p=ptr_of(parts(st[2])[1])
        if p is not None:
            slot=f"(slot {formats[p]} {indices[p]})";ty=f"(M.float {formats[p]})";pos=active.index(p)
            a=f"(M.assign {st[1]} (M.operand (M.copy {indices[p]})))"
            return seq(a,nr),f"(loading {st[1]} (M.seq {a} M.skip) refl (the_storage {ty} {slot} {pos} refl refl refl) tt refl {pr} refl)"
    assert tag in ("M.assign","M.store","M.vector","M.bulk","M.call","M.read_constant","M.label"),tag
    # Unknown pointer usage is refused by the checked is_unrelated reflexivity.
    return seq(stmt,nr),f"(same_leaf {stmt} refl {pr})"

newbody,proof=transform(oldbody)
assert set(selected)==seen, seen
proof=proof.replace("(same_","\n    (same_").replace("(at_end","\n    (at_end").replace("(promoting","\n    (promoting")
header="""-- SPDX-License-Identifier: LicenseRef-MITNC-1.0
from FmaStoragePromotion.ActualWholePromotion use old
from FmaStoragePromotion.ActualMirPromotion use nothing
from FmaStoragePromotion.AllLayout use plan, layout, slot, blank_none, more
from RattleIeee.Float use binary32, binary64
from RattleDenotation.Context use Context
use RattleLanguage.Syntax as M
from RattleMirOptimizer.Operands use with_body
from RattleMirOptimizer.Promote use Promotes, IsPromotion, same_leaf, same_final, same_storage, same_block, same_exit, same_cond, same_loop, at_end, promoting, storing, loading, the_storage
from RattleMirOptimizer.Optimized use Pass, by_promoting
from std.List use [], ◌∷◌
from std.Logic use inl
from std.Path use refl

"""
output=header+f"""abbrev pub new_body : Context → M.Body
new_body ctx = {newbody}

pub actual_whole_promotes : (ctx : Context) → Promotes (plan ctx) (record {{pointers = []; exits = []}}) nothing old.body (new_body ctx) nothing
actual_whole_promotes ctx = {proof}

pub actual_promotion : (ctx : Context) → IsPromotion ctx old more (new_body ctx)
actual_promotion ctx = record {{has_layouts = refl; scratch = 558; storage = (plan ctx).storage; rewrite = (layout ctx, actual_whole_promotes ctx)}}

pub actual_pass : (ctx : Context) → Pass ctx old (with_body old more (new_body ctx))
actual_pass ctx = by_promoting more (new_body ctx) (actual_promotion ctx)
"""
(ROOT/"src/AllWhole.antt").write_text("\n".join(line.rstrip() for line in output.splitlines()) + "\n")
