# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Generate conservative control-flow propagation with checked subset receipts.

All proposed facts are optional. Intersect actual outgoing paths at
branches/blocks, reset at loop headers, and never use a fact without
its typed AnTT Propagated witness. Unreachable tails are removed only
through the existing cut_short semantic theorem.
"""
from pathlib import Path
import sys,json
from dataclasses import dataclass
ROOT=Path(sys.argv[1]).resolve()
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
def retained(x, facts):
    result=[]
    for i,(y,a) in enumerate(facts):
        if y!=x and copied_local(a)!=x:result.append((i,y,a))
    # Keep current facts bounded solely as a certificate search heuristic.
    return result[:8]  # bounded candidate fact window; all discarded facts are optional

def list_proof(kept):
    pf="tt"
    for i,y,a in reversed(kept):
        pf=f"((refl, ((λ eq. absurd (omega only eq)), (record {{position = {i}; found = refl}}))), {pf})"
    return pf

@dataclass
class Node:
    new:str
    normal:object
    exits:dict
    prove:object

def joined(a,b):
    out={i:list(v) for i,v in a.items()}
    for i,v in b.items():out.setdefault(i,[]).extend(v)
    return out

def intersection(paths):
    paths=[p for p in paths if p is not None]
    if not paths:return None
    return [item for item in paths[0] if all(item in p for p in paths[1:])]

def endfmt(facts):
    return "none" if facts is None else "some "+fmtfacts(facts)

def cover(before,after):
    if before is None:return "tt"
    assert after is not None and all(item in before for item in after),(before,after)
    if before==after:return f"(same_implies {fmtfacts(before)})"
    if not after:return f"(empty_implies {fmtfacts(before)})"
    pf="tt"
    for fact in reversed(after):
        pos=before.index(fact)
        pf=f"((record {{position = {pos}; found = refl}}), {pf})"
    return f"(subset_implies {fmtfacts(before)} {fmtfacts(after)} {pf})"

def weaken(facts,natural,desired,proof):
    if natural==desired:return proof
    return f"(forgetting {{more = {endfmt(natural)}}} {{after = {endfmt(desired)}}} (same_implies {fmtfacts(facts)}) {proof} {cover(natural,desired)})"

def append(a,b):
    if a=="M.skip":return b
    _,st,rest=parts(a);return seq(st,append(rest,b))

def statement(stmt,facts):
    global group_count,copy_rewrites,fma_rewrites,operation_counts,constant_rewrites
    st=["M.unreachable"] if stmt=="M.unreachable" else parts(stmt)
    tag=st[0];ns=stmt
    if tag=="M.assign":
        x=int(st[1]);rv=st[2];ft=parts(rv)
        retained_list=retained(x,facts);kept=[(y,a) for _,y,a in retained_list]
        kept_proof=list_proof(retained_list)
        assignment=f"(retain_assignment {x} _ {fmtfacts(facts)} {fmtfacts(kept)} {kept_proof})"
        if ft[0]=="M.operand":
            a=ft[1];b,proof=op_proof(a,facts)
            copy_rewrites+=int(a!=b)
            ns=f"(M.assign {x} (M.operand {b}))"
            if copied_local(b)!=x:
                group_count+=1
                sp=f"(of_assign {x} (in_operand {proof}) (stays (M.operand {b})) (add_copy_filtered ctx {x} {b} {fmtfacts(facts)} {fmtfacts(kept)} refl {kept_proof}))"
                kept=[(x,b),*kept]
            else:
                sp=f"(of_definition {x} (in_assign (in_operand {proof})) {assignment})"
        else:
            terminal=scalar_terminal(rv)
            if terminal:
                f,offset=terminal;rs=[]
                for a in f[offset:]:
                    b,pf=op_proof(a,facts)
                    if b.startswith("(M.constant ") and (f[0] not in ("M.binary","M.unary") or not f[2].startswith("(M.int ")):
                        b,pf=op_proof(a,[])
                    rs.append((b,pf))
                n=sum(a!=b for a,(b,_) in zip(f[offset:],rs));operation_counts[f[0]]=operation_counts.get(f[0],0)+n
                if f[0]=="M.mul_add":fma_rewrites+=n
                constant_rewrites+=sum(a!=b and b.startswith("(M.constant ") for a,(b,_) in zip(f[offset:],rs))
                newval="("+" ".join([*f[:offset],*[b for b,_ in rs]])+")"
                ns=f"(M.assign {x} {newval})"
                pf="(in_"+f[0][2:]+" "+" ".join([*f[1:offset],*[p for _,p in rs]])+")"
            else:
                pf=val_proof(rv)
            sp=f"(of_definition {x} (in_assign {pf}) {assignment})"
        return Node(seq(ns,"M.skip"),kept,{},lambda exits:sp)
    if tag=="M.store":
        pl,cp=place_proof(st[1]);b,pf=op_proof(st[2],facts)
        ns=f"(M.store {st[1]} {b})"
        operation_counts["M.store"]=operation_counts.get("M.store",0)+int(b!=st[2])
        sp=f"(of_store {pl} {cp} {pf})"
        return Node(seq(ns,"M.skip"),facts,{},lambda exits:sp)
    if tag=="M.with_storage":
        x=int(st[1]);kept_list=retained(x,facts);inside=[(y,a) for _,y,a in kept_list]
        body=walk(st[3],inside)
        assigned=f"(retain_assignment {x} _ {fmtfacts(facts)} {fmtfacts(inside)} {list_proof(kept_list)})"
        return Node(seq(f"(M.with_storage {x} {st[2]} {body.new})","M.skip"),body.normal,body.exits,
                    lambda exits:f"(of_storage {x} {st[2]} {assigned} {body.prove(exits)})")
    if tag=="M.block":
        body=walk(st[1],facts)
        paths=[body.normal,*body.exits.get(0,[])]
        normal=intersection(paths)
        outside={i-1:ps for i,ps in body.exits.items() if i>0}
        return Node(seq(f"(M.block {body.new})","M.skip"),normal,outside,
                    lambda exits:f"(of_block {weaken(facts,body.normal,normal,body.prove([normal,*exits]))})")
    if tag=="M.loop":
        body=walk(st[1],[])
        outside={i-1:ps for i,ps in body.exits.items() if i>0}
        def proof(exits):
            b=weaken([],body.normal,[],body.prove([[],*exits]))
            p=f"(of_loop {b})"
            if facts:p=f"(forgetting {{more = none}} {{after = none}} (empty_implies {fmtfacts(facts)}) {p} tt)"
            return p
        return Node(seq(f"(M.loop {body.new})","M.skip"),None,outside,proof)
    if tag=="M.cond":
        # Do not rewrite the test or refine branches; only preserve facts
        # already known before the condition and intersect normal outputs.
        t=walk(st[2],facts);f=walk(st[3],facts);normal=intersection([t.normal,f.normal])
        def proof(exits):
            tp=weaken(facts,t.normal,normal,t.prove(exits));fp=weaken(facts,f.normal,normal,f.prove(exits))
            return f"(of_cond {op_proof(st[1],[])[1]} (without_key {st[1]}) (without_key {st[1]}) {tp} {fp} written_cond)"
        return Node(seq(f"(M.cond {st[1]} {t.new} {f.new})","M.skip"),normal,joined(t.exits,f.exits),proof)
    if tag=="M.exit":
        depth=int(st[1])
        def proof(exits):
            assert depth<len(exits),(depth,len(exits))
            expected=exits[depth]
            return f"(of_exit {depth} (λ wanted found. rw (← some-injective _ _ found) {cover(facts,expected)}))"
        return Node(seq(stmt,"M.skip"),None,{depth:[facts]},proof)
    if tag=="M.return":
        b,proof=op_proof(st[1],facts)
        return Node(seq(f"(M.return {b})","M.skip"),None,{},lambda exits:f"(of_return {proof})")
    if tag=="M.unreachable":
        return Node(seq(stmt,"M.skip"),None,{},lambda exits:"of_unreachable")
    raise ValueError(tag)

def walk(body,facts):
    if body=="M.skip":return Node(body,facts,{},lambda exits:"nothing_left")
    _,stmt,rest=parts(body)
    a=statement(stmt,facts)
    if a.normal is None:
        if rest=="M.skip":return a
        return Node(a.new,None,a.exits,lambda exits:f"(cut_short {rest} {a.prove(exits)})")
    b=walk(rest,a.normal)
    return Node(append(a.new,b.new),b.normal,joined(a.exits,b.exits),
                lambda exits:f"(in_turn {a.prove(exits)} {b.prove(exits)})")

def transform(body):
    end=walk(body,[])
    assert not end.exits,end.exits
    return end.new,weaken([],end.normal,[],end.prove([]))
new,proof=transform(body)
print("groups",group_count,"copy rewrites",copy_rewrites,"fma rewrites",fma_rewrites)
proof=proof.replace("(in_turn","\n    (in_turn")
header="""-- SPDX-License-Identifier: LicenseRef-MITNC-1.0
from FmaGenericPromotion.Joined use joined
from FmaGenericPromotion.PropagationHelpers use empty_implies, retain_assignment, add_copy_filtered, same_implies, subset_implies
from RattleDenotation.Context use Context
from RattleIeee.Float use binary32, binary64
from RattleLanguage.Syntax use local_types, Function
from RattleMirOptimizer.Operands use with_body, in_operand, in_load, in_deref, in_binary, in_mul_add, in_bit_cast, in_truncating_cast, in_cast, in_saturating_cast, in_rounding_cast, in_unary, in_intrinsic, both_empty, both_next, in_assign, written_cond
from RattleMirOptimizer.Propagate use Propagated, IsPropagation, by_itself, by_fact, nothing_left, in_turn, cut_short, forgetting, of_definition, of_assign, of_store, from_pointer, of_storage, of_block, of_loop, of_cond, without_key, of_exit, of_return, of_unreachable, equals, stays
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
