# SPDX-License-Identifier: LicenseRef-MITNC-1.0
from pathlib import Path
import re,sys,json
ROOT=Path(sys.argv[1]).resolve()
ALL_SCALAR_OPS="--all-scalar-ops" in sys.argv[2:]
CONST="--constant-ops" in sys.argv[2:]
assert not CONST or ALL_SCALAR_OPS
constant_rewrites=0
body=(ROOT/"src/Joined.antt").read_text().split("joined ctx = record (promoted ctx) {body = ",1)[1].split("\nabbrev pub dead",1)[0].strip()[:-1]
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



def seq(a,b):return f"(M.seq {a} {b})"
def fmtfacts(facts):
    if not facts:return "[]"
    return "[ "+", ".join(f"({x}, equals {a})" for x,a in facts)+" ]"
def op_proof(a,facts):
    t=parts(a)
    if t[0]=="M.copy":
        x=int(t[1])
        for i,(y,b) in enumerate(facts):
            if x==y:return b,f"(by_fact {x} {b} omega (record {{position = {i}; found = refl}}))"
    return a,f"(by_itself {a} refl)"
def place_proof(p):
    t=parts(p)
    assert t[0]=="M.deref",p
    a=op_proof(t[1],[])[1]
    return f"(in_deref {t[2]} {a})",f"(from_pointer {t[1]} {t[2]})"
def val_proof(value):
    t=parts(value);tag=t[0]
    def op(a):return op_proof(a,[])[1]
    if tag=="M.operand":return f"(in_operand {op(t[1])})"
    if tag=="M.load":return f"(in_load {place_proof(t[1])[0]})"
    if tag=="M.binary":return f"(in_binary {t[1]} {t[2]} {op(t[3])} {op(t[4])})"
    if tag=="M.mul_add":return f"(in_mul_add {t[1]} {t[2]} {op(t[3])} {op(t[4])} {op(t[5])})"
    if tag in ["M.bit_cast","M.truncating_cast","M.cast","M.saturating_cast"]:return f"(in_{tag[2:]} {t[1]} {t[2]} {op(t[3])})"
    if tag=="M.rounding_cast":return f"(in_rounding_cast {t[1]} {t[2]} {t[3]} {op(t[4])})"
    if tag=="M.unary":return f"(in_unary {t[1]} {t[2]} {op(t[3])})"
    if tag=="M.intrinsic":
        args=parts(t[2]);assert args[-2:]==["∷","[]"]
        a="("+" ".join(args[:-2])+")"
        return f"(in_intrinsic {t[1]} (both_next {op(a)} both_empty))"
    raise ValueError(value[:100])
group_count=0;copy_rewrites=0;fma_rewrites=0;operation_counts={}
def scalar_terminal(value):
    f=parts(value);tag=f[0]
    if ALL_SCALAR_OPS:
        scalar=lambda t:t.startswith(("(M.float ","(M.int "))
        if tag in ("M.binary","M.unary") and scalar(f[2]):
            return f,3
        if tag=="M.rounding_cast" and scalar(f[2]) and scalar(f[3]):
            return f,4
        if tag in ("M.bit_cast","M.truncating_cast","M.cast","M.saturating_cast") and scalar(f[1]) and scalar(f[2]):
            return f,3
    if tag in ("M.mul_add","M.binary","M.unary") and f[2].startswith("(M.float "):
        return f,3
    if tag=="M.rounding_cast" and f[2].startswith("(M.float ") and f[3].startswith("(M.float "):
        return f,4
    # The remaining scalar cast forms are intentionally not selected in
    # this first broader experiment; preserve their original source shape.
    return None
def copied_local(q):
    t=parts(q)
    return int(t[1]) if t[0]=="M.copy" else None
def group(body):
    prefix=[];tmp=body
    while tmp!="M.skip":
        _,stmt,rest=parts(tmp)
        if not stmt.startswith("(M.assign "):break
        t=parts(stmt)
        if t[2].startswith("(M.operand (M.copy ") or (CONST and t[2].startswith("(M.operand (M.constant ")):

            prefix.append((int(t[1]),parts(t[2])[1]));tmp=rest
        else:
            terminal=scalar_terminal(t[2])
            if terminal and prefix:
                # Conservative stability test before generating a fact:
                # neither its local, nor any earlier live alias may be
                # overwritten inside this straight-line group.
                facts=[]
                for x,a in prefix:
                    b,_=op_proof(a,facts)
                    if x in [i for i,_ in facts] or any(x==copied_local(q) for _,q in facts) or x==copied_local(b):return None
                    facts.insert(0,(x,b))
                f,offset=terminal
                new=[op_proof(a,facts)[0] for a in f[offset:]]
                if any(a!=b and b.startswith("(M.constant ") for a,b in zip(f[offset:],new)):
                    if f[0] not in ("M.binary","M.unary") or not f[2].startswith("(M.int "):
                        return None
                if any(a!=b for a,b in zip(f[offset:],new)):
                    return prefix,t,tmp,rest,terminal
            break
    return None
def transform(body):
    global group_count,copy_rewrites,fma_rewrites,operation_counts,constant_rewrites
    if body=="M.skip":return body,"nothing_left"
    g=group(body)
    if g:
        prefix,t,last,rest,terminal=g;group_count+=1
        facts=[];output=[];proofs=[]
        for x,a in prefix:
            b,repl=op_proof(a,facts)
            if a!=b:copy_rewrites+=1
            assert x not in [i for i,_ in facts]
            assert all(x!=copied_local(q) for _,q in facts)
            assert x!=copied_local(b)
            before=fmtfacts(facts)
            stable="tt"
            for _ in facts[::-1]:stable=f"(((λ eq. absurd (omega only eq)),refl), {stable})"
            proofs.append(f"(of_assign {x} (in_operand {repl}) (stays (M.operand {b})) (add_copy ctx {x} {b} {before} refl {stable}))")
            output.append(f"(M.assign {x} (M.operand {b}))")
            facts.insert(0,(x,b))
        f,offset=terminal; rs=[op_proof(a,facts) for a in f[offset:]]
        rewritten=sum(a!=b for a,(b,_) in zip(f[offset:],rs))
        constant_rewrites+=sum(a!=b and b.startswith("(M.constant ") for a,(b,_) in zip(f[offset:],rs))
        if f[0]=="M.mul_add":fma_rewrites+=rewritten
        operation_counts[f[0]]=operation_counts.get(f[0],0)+rewritten
        newval="("+" ".join([*f[:offset],*[b for b,_ in rs]])+")"
        output.append(f"(M.assign {t[1]} {newval})")
        rvalue_proof="(in_"+f[0][2:]+" "+" ".join([*f[1:offset],*[p for _,p in rs]])+")"
        proofs.append(f"(of_assign {t[1]} {rvalue_proof} (stays {newval}) (empty_assignment {t[1]} _ {fmtfacts(facts)}))")
        nr,pr=transform(rest)
        for st,p in reversed(list(zip(output,proofs))):nr=seq(st,nr);pr=f"(in_turn {p} {pr})"
        return nr,pr
    _,stmt,rest=parts(body)
    st=["M.unreachable"] if stmt=="M.unreachable" else parts(stmt)
    tag=st[0]
    nr,pr=transform(rest)
    ns=stmt
    lift=lambda p: f"(forgetting {{more = none}} {{after = some []}} (empty_implies []) {p} tt)"
    if tag=="M.assign":sp=f"(of_definition {st[1]} (in_assign {val_proof(st[2])}) (empty_assignment {st[1]} _ []))"
    elif tag=="M.store":
        pl,cp=place_proof(st[1]);sp=f"(of_store {pl} {cp} {op_proof(st[2],[])[1]})"
    elif tag=="M.with_storage":
        ni,pi=transform(st[3]);ns=f"(M.with_storage {st[1]} {st[2]} {ni})"
        sp=f"(of_storage {st[1]} {st[2]} (empty_assignment {st[1]} _ []) {pi})"
    elif tag in ["M.block","M.loop"]:
        ni,pi=transform(st[1]);ns=f"({tag} {ni})"
        sp=f"(of_{tag[2:]} {pi})"
        if tag=="M.loop":sp=lift(sp)
    elif tag=="M.cond":
        a,pa=transform(st[2]);b,pb=transform(st[3]);ns=f"(M.cond {st[1]} {a} {b})"
        sp=f"(of_cond {op_proof(st[1],[])[1]} (without_key {st[1]}) (without_key {st[1]}) {pa} {pb} written_cond)"
    elif tag=="M.exit":sp=lift(f"(of_exit {st[1]} (λ wanted found. exit_covers wanted (some-injective _ _ found)))")
    elif tag=="M.return":sp=lift(f"(of_return {op_proof(st[1],[])[1]})")
    elif tag=="M.unreachable":sp=lift("of_unreachable")
    else:raise ValueError(tag)
    return seq(ns,nr),f"(in_turn {sp} {pr})"
new,proof=transform(body)
print("groups",group_count,"copy rewrites",copy_rewrites,"fma rewrites",fma_rewrites)
proof=proof.replace("(in_turn","\n    (in_turn")
header="""-- SPDX-License-Identifier: LicenseRef-MITNC-1.0
from FmaGenericPromotion.Joined use joined
from FmaGenericPromotion.PropagationHelpers use empty_implies, empty_assignment, add_copy, exit_covers
from RattleDenotation.Context use Context
from RattleIeee.Float use binary32, binary64
from RattleLanguage.Syntax use local_types, Function
from RattleMirOptimizer.Operands use with_body, in_operand, in_load, in_deref, in_binary, in_mul_add, in_bit_cast, in_truncating_cast, in_cast, in_saturating_cast, in_rounding_cast, in_unary, in_intrinsic, both_empty, both_next, in_assign, written_cond
from RattleMirOptimizer.Propagate use Propagated, IsPropagation, by_itself, by_fact, nothing_left, in_turn, forgetting, of_definition, of_assign, of_store, from_pointer, of_storage, of_block, of_loop, of_cond, without_key, of_exit, of_return, of_unreachable, equals, stays
from RattleMirOptimizer.Optimized use Pass, by_propagating
from std.List use [], ◌∷◌
from std.Option use some, none, some-injective
from std.Path use refl
use RattleLanguage.Syntax as M

"""
output=header+f"""abbrev pub propagated : Context → Function
propagated ctx = with_body (joined ctx) [] ({new})

pub body_proof : (ctx : Context) → Propagated ctx (local_types (joined ctx)) (local_types (propagated ctx)) [] [] (joined ctx).body (propagated ctx).body (some [])
body_proof ctx = {proof}

pub pass : (ctx : Context) → Pass ctx (joined ctx) (propagated ctx)
pass ctx = by_propagating [] (propagated ctx).body (record {{has_layouts = refl; ending = some []; of_body = body_proof ctx}})
"""
(ROOT/"src/Propagated.antt").write_text("\n".join(line.rstrip() for line in output.splitlines())+"\n")

(ROOT/"propagation-receipt.json").write_text(json.dumps({"groups":group_count,"copy_rewrites":copy_rewrites,"fma_rewrites":fma_rewrites,"operation_rewrites":operation_counts,"constant_rewrites":constant_rewrites},indent=2)+"\n")
