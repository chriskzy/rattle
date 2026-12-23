#!/usr/bin/env python3
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Conservative automatic private scalar-FP promotion discovery.

Input: a generated Stage0 Mir*.antt file and closed monomorphic function ID.
Output: a fresh offline AnTT certificate project, or a refusal/no-candidate
receipt. Never edits source, the compiler, the source MIR, or linked images.
A generated certificate is not a semantic approval until AnTT checks it and
the separate source-identity/program-composition bridge checks cold.
"""
from pathlib import Path
from collections import Counter
import argparse, hashlib, json, re, sys

HERE = Path(__file__).resolve().parent
ALL_SCALARS=False
FP_TYPES={"(M.float binary32)":"binary32","(M.float binary64)":"binary64"}
SCALAR_TYPES={"(M.float binary32)":"f32_kind","(M.float binary64)":"f64_kind",
              "(M.int M.u32)":"u32_kind","(M.int M.u64)":"u64_kind"}
def accepted_types():return SCALAR_TYPES if ALL_SCALARS else FP_TYPES
def type_of_format(fmt):return next(ty for ty,f in accepted_types().items() if f==fmt)

def balanced(s, start, opening="(", closing=")"):
    level = 0
    for j in range(start, len(s)):
        level += (s[j] == opening) - (s[j] == closing)
        if level == 0:
            return s[start:j+1]
    raise ValueError("unbalanced expression")

def parts(s):
    if not s.startswith("(") or not s.endswith(")"): raise ValueError("expected parenthesized expression")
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


def get_function(raw, function_id):
    marker = re.compile(r"RattleReference\.Encoding\.BuiltIn\.of_code "+str(function_id)+r"\s+(record \{generics)")
    found=list(marker.finditer(raw))
    if len(found)!=1: raise ValueError("missing or ambiguous exact closed function")
    start=found[0].start(1)
    func="record "+balanced(raw,start+len("record "),"{","}")
    if not re.search(r"generics = record \{parameter_count = 0;",func):
        raise ValueError("generic function not supported")
    if "; parameters = [];" not in func:
        raise ValueError("only closed no-parameter function is supported")
    locs=func.split("variables = ",1)[1].split("; body = ",1)[0].strip().split(" ∷ ")
    if locs.pop()!="[]":raise ValueError("unknown local type list encoding")
    body=func.split("; body = ",1)[1][:-1].strip()
    if body!="M.skip" and not body.startswith("("):body="("+body+")"
    return func,locs,body

def inspect(body,active=()):
    """Yield reachable lexical storage declarations and leaf statements.
    Structural branch traversal is conservative; both conditional arms are
    inspected. Loop continuation is unreachable under this MIR construct."""
    while body!="M.skip":
        head,stmt,rest=parts(body)
        if head!="M.seq":raise ValueError("unsupported body encoding "+head)
        st=["M.unreachable"] if stmt=="M.unreachable" else parts(stmt)
        tag=st[0]
        if tag=="M.with_storage":
            ptr=int(st[1]);ty=st[2]
            yield ("storage",ptr,ty,active)
            yield from inspect(st[3],active+(ptr,))
        elif tag=="M.block":
            yield from inspect(st[1],active)
        elif tag=="M.loop":
            yield from inspect(st[1],active)
            return
        elif tag=="M.cond":
            yield ("leaf",st[1],None,active)
            yield from inspect(st[2],active)
            yield from inspect(st[3],active)
        elif tag in ("M.assign","M.store","M.vector","M.bulk","M.call","M.read_constant","M.label","M.return","M.abort","M.exit","M.unreachable"):
            yield ("leaf",stmt,None,active)
            if tag in ("M.return","M.abort","M.exit","M.unreachable"):return
        else:
            raise ValueError("unsupported control/statement "+tag)
        body=rest

def place_pointer(place):
    if not place.startswith("(M.deref "):return None
    st=parts(place)
    if len(st)!=3 or not st[1].startswith("(M.copy "):return None
    if st[2] not in accepted_types():return None
    return int(parts(st[1])[1]),accepted_types()[st[2]]

def discover(body,types):
    events=list(inspect(body))
    binds=Counter(i for tag,i,_,_ in events if tag=="storage")
    formats={i:accepted_types()[ty] for tag,i,ty,_ in events
             if tag=="storage" and ty in accepted_types()}
    reasons={i:[] for i in formats}
    reads=Counter();writes=Counter()
    for i in formats:
        if binds[i]!=1:reasons[i].append("multiple bindings")
        if i>=len(types) or types[i]!="M.non_null":reasons[i].append("unexpected pointer type")
    for tag,item,_,active in events:
        if tag!="leaf":continue
        # Every use of a candidate local is accounted for. The only accepted
        # use is the exact direct typed dereference inside its lexical scope.
        occurrences=Counter(map(int,re.findall(r"\bM\.copy (\d+)\b",item)))
        st=["M.unreachable"] if item=="M.unreachable" else (parts(item) if item.startswith("(") else [])
        if st and st[0] in ("M.assign","M.vector","M.bulk","M.call","M.read_constant"):
            target=int(st[1])
            if target in formats:reasons[target].append("pointer overwritten")
        ptr=None;kind=None
        if st and st[0]=="M.store":ptr=place_pointer(st[1]);kind="write"
        elif st and st[0]=="M.assign" and st[2].startswith("(M.load "):
            ptr=place_pointer(parts(st[2])[1]);kind="read"
        if ptr:
            i,f=ptr
            if i in formats and f==formats[i] and i in active:
                occurrences[i]-=1
                (reads if kind=="read" else writes)[i]+=1
        for i,n in occurrences.items():
            if i in formats and n:
                reasons[i].append("escape, wrong-type or out-of-scope access")
    selected=[]
    for i in formats:
        if not reads[i] or not writes[i]:reasons[i].append("not both loaded and stored")
        if not reasons[i]:selected.append(i)
    return selected,formats,{str(i):sorted(set(r)) for i,r in reasons.items() if r},reads,writes

seen=set()
def transform(body, depth=0, active=()):
    if body == "M.skip":return body,"(at_end _ nothing)"
    head, stmt, rest=parts(body)
    if head!="M.seq":raise ValueError("unsupported body encoding")
    if stmt=="M.unreachable":return body,f"(same_final _ _ _ {stmt} {rest} {rest} refl)"
    st=parts(stmt);tag=st[0]
    if tag in ("M.return","M.abort"):return body,f"(same_final _ _ _ {stmt} {rest} {rest} refl)"
    if tag=="M.exit":return body,f"(same_exit _ _ _ {st[1]} {rest} {rest} (λ _ _ _ p. p))"
    def seq(x,y):return f"(M.seq {x} {y})"
    nr,pr=transform(rest,depth,active)
    if tag=="M.with_storage":
        ptr,ty,inner=st[1:];p=int(ptr)
        if p in selected:
            if p in seen or ty!=type_of_format(formats[p]):raise ValueError("inconsistent promotion scope")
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
        p=int(parts(op)[1]);return p if p in selected and ty==type_of_format(formats[p]) else None
    if tag=="M.store":
        p=ptr_of(st[1])
        if p is not None:
            slot=f"(slot {formats[p]} {indices[p]})";ty=type_of_format(formats[p]);pos=active.index(p)
            a=f"(M.assign {indices[p]} (M.operand {st[2]}))"
            return seq(a,nr),f"(storing {st[2]} (M.seq {a} M.skip) refl (the_storage {ty} {slot} {pos} refl refl refl) tt refl {pr} refl)"
    if tag=="M.assign" and st[2].startswith("(M.load "):
        p=ptr_of(parts(st[2])[1])
        if p is not None:
            slot=f"(slot {formats[p]} {indices[p]})";ty=type_of_format(formats[p]);pos=active.index(p)
            a=f"(M.assign {st[1]} (M.operand (M.copy {indices[p]})))"
            return seq(a,nr),f"(loading {st[1]} (M.seq {a} M.skip) refl (the_storage {ty} {slot} {pos} refl refl refl) tt refl {pr} refl)"
    if tag not in ("M.assign","M.store","M.vector","M.bulk","M.call","M.read_constant","M.label"):raise ValueError("unsupported statement "+tag)
    # Unknown pointer usage is refused by the checked is_unrelated reflexivity.
    return seq(stmt,nr),f"(same_leaf {stmt} refl {pr})"


def write_certificate(out,func,types,oldbody,selected,formats):
    # The existing architecture-neutral optimizer theorem checks this
    # generated proof, including every unrelated leaf and fresh typed home.
    global indices,seen
    n=len(types); upper=n+len(selected)
    indices={p:n+i for i,p in enumerate(selected)};seen=set()
    newbody,proof=transform(oldbody)
    if set(selected)!=seen:raise ValueError("scope discovery and certificate differ")
    proof=proof.replace("(same_","\n    (same_").replace("(at_end","\n    (at_end").replace("(promoting","\n    (promoting")
    src=out/"src";src.mkdir()
    (src/"Lib.antt").write_text("pub mod Source\npub mod Layout\npub mod Promotion\n")
    (src/"Source.antt").write_text("""-- SPDX-License-Identifier: LicenseRef-MITNC-1.0
use RattleLanguage.Syntax as M
from RattleLanguage.Syntax use local_types
from RattleIeee.Float use binary32, binary64
from std.List use List, [], ◌∷◌
abbrev pub old : M.Function
old = """+func+"""
abbrev pub types : List M.Ty
types = local_types old
""")
    # Reuse generic list-layout proof, instantiating only the discovered
    # finite table. It proves each local type, fresh range and injectivity.
    layout=(HERE/"src/AllLayout.antt").read_text()
    if ALL_SCALARS:
        layout=layout.replace("from RattleLanguage.Syntax use Ty, Local","from RattleLanguage.Syntax use Ty, Local, u32, u64")
        layout=layout.replace("pub record Entry : Type 0 where",'pub data ScalarKind : Type 0 where\n  f32_kind f64_kind u32_kind u64_kind : ScalarKind\n\nabbrev pub kind_type : ScalarKind → Ty\nkind_type f32_kind = Ty.float binary32\nkind_type f64_kind = Ty.float binary64\nkind_type u32_kind = Ty.int u32\nkind_type u64_kind = Ty.int u64\n\npub record Entry : Type 0 where')
        layout=layout.replace("pub format : Format","pub format : ScalarKind").replace("Ty.float e.format","kind_type e.format")
        layout=layout.replace("pub slot : Format","pub slot : ScalarKind").replace("scalar (Ty.float format)","scalar (kind_type format)")
        begin=layout.index("  pub blank_none :");end=layout.index("\n  abbrev Good",begin)
        blank="  pub blank_none : (kind : ScalarKind) → blank_value ctx.declarations (scalar (kind_type kind)) ≡ none\n"
        for kind in SCALAR_TYPES.values():
            blank+=f"  blank_none {kind} = check ctx.declarations.target.endianness refl\n    where\n      check : (e : Endianness) → ctx.declarations.target.endianness ≡ e → blank_value ctx.declarations (scalar (kind_type {kind})) ≡ none\n      check little_endian eq = rw eq refl\n      check big_endian eq = rw eq refl\n"
        layout=layout[:begin]+blank+layout[end:]
    layout=layout.replace("FmaStoragePromotion.ActualMir","FmaGenericPromotion.Source")
    a=layout.index("entries = [");b=layout.index("\n\nabbrev pub more",a)
    # Strip the fixture's table before replacing numeric bounds.
    layout=layout[:a]+"<ENTRIES>"+layout[b:]
    a=layout.index("  all_good =");b=layout.index("\n\n  slot_entry",a)
    layout=layout[:a]+"<ALLGOOD>"+layout[b:]
    layout=re.sub(r"\b490\b",str(n),layout)
    layout=re.sub(r"\b558\b",str(upper),layout)
    rows=[f'record {{ptr = {p}; local = {indices[p]}; format = {formats[p]}}}' for p in selected]
    layout=layout.replace("<ENTRIES>","entries = [ "+",\n    ".join(rows)+" ]")
    good="  all_good = "+('((refl, omega, omega, refl),\n     '*len(selected))+"tt"+')'*len(selected)
    layout=layout.replace("<ALLGOOD>",good)
    (src/"Layout.antt").write_text(layout)
    header="""-- SPDX-License-Identifier: LicenseRef-MITNC-1.0
from FmaGenericPromotion.Source use old
from FmaGenericPromotion.Layout use plan, layout, slot, blank_none, more
from RattleIeee.Float use binary32, binary64
from RattleDenotation.Context use Context
use RattleLanguage.Syntax as M
from RattleMirOptimizer.Operands use with_body
from RattleMirOptimizer.Promote use Known, Promotes, IsPromotion, same_leaf, same_final, same_storage, same_block, same_exit, same_cond, same_loop, at_end, promoting, storing, loading, the_storage
from RattleMirOptimizer.Optimized use Pass, by_promoting
from std.Bool use false
from std.List use [], ◌∷◌
from std.Logic use inl
from std.Path use refl
abbrev nothing : Known
nothing _ _ _ = false

"""
    if ALL_SCALARS:header=header.replace("slot, blank_none, more","slot, blank_none, more, f32_kind, f64_kind, u32_kind, u64_kind")
    output=header+f"""abbrev pub new_body : Context → M.Body
new_body ctx = {newbody}
pub actual_whole_promotes : (ctx : Context) → Promotes (plan ctx) (record {{pointers = []; exits = []}}) nothing old.body (new_body ctx) nothing
actual_whole_promotes ctx = {proof}
pub actual_promotion : (ctx : Context) → IsPromotion ctx old more (new_body ctx)
actual_promotion ctx = record {{has_layouts = refl; scratch = {upper}; storage = (plan ctx).storage; rewrite = (layout ctx, actual_whole_promotes ctx)}}
pub actual_pass : (ctx : Context) → Pass ctx old (with_body old more (new_body ctx))
actual_pass ctx = by_promoting more (new_body ctx) (actual_promotion ctx)
"""
    (src/"Promotion.antt").write_text("\n".join(line.rstrip() for line in output.splitlines())+"\n")
    project=json.loads((HERE/"antt-project.json").read_text())
    project["name"]="FmaGenericPromotion"
    project["mounts"]={k:str((HERE/v).resolve()) for k,v in project["mounts"].items()}
    (out/"antt-project.json").write_text(json.dumps(project,indent=2)+"\n")

def main():
    global selected,formats,ALL_SCALARS
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("mir",type=Path);p.add_argument("function_id",type=int);p.add_argument("output",type=Path)
    p.add_argument("--all-scalars",action="store_true")
    args=p.parse_args();ALL_SCALARS=args.all_scalars;out=args.output
    if out.exists():raise SystemExit("output must be a fresh directory")
    out.mkdir(parents=True)
    raw=args.mir.read_text()
    report={"input_sha256":hashlib.sha256(args.mir.read_bytes()).hexdigest(),"function_id":args.function_id}
    try:
        func,types,body=get_function(raw,args.function_id)
        selected,formats,rejected,reads,writes=discover(body,types)
        report.update(old_locals=len(types),selected=selected,rejected=rejected,
            reads={str(i):reads[i] for i in selected},writes={str(i):writes[i] for i in selected},
            status="candidate" if selected else "no_candidate")
        if selected:write_certificate(out,func,types,body,selected,formats)
    except (ValueError,AssertionError,IndexError,KeyError,RecursionError) as error:
        report.update(status="refused",reason=str(error))
        # A partial certificate is not usable; retain no generated module.
        import shutil
        if (out/"src").exists():shutil.rmtree(out/"src")
        if (out/"antt-project.json").exists():(out/"antt-project.json").unlink()
    (out/"receipt.json").write_text(json.dumps(report,indent=2)+"\n")
    print(report["status"],len(report.get("selected",[])),"selected; check receipt")

if __name__=="__main__":main()
