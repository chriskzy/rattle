#!/usr/bin/env python3
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Generate exact no-read proof witnesses for original compact typed MIR.

The independent checker, not this scan, decides whether a binding is dead.
Reject unsupported statement/rvalue syntax rather than assume independence.
"""
from pathlib import Path
import re,sys,collections,argparse
ap=argparse.ArgumentParser(description=__doc__)
ap.add_argument("source",type=Path)
ap.add_argument("output",type=Path)
ap.add_argument("ids",type=int,nargs="*")
ap.add_argument("--negative",action="store_true")
args=ap.parse_args()
if args.output.exists():raise SystemExit("fresh output required")
s=args.source.read_text()
b=s.split('compact ctx = record (swept ctx) {variables = compact_types; body = ',1)[1].split('\n',1)[0].strip()[:-1]
def parts(s):
 assert s[0]=='(' and s[-1]==')',s[:40]
 out=[];i=1
 while i<len(s)-1:
  if s[i].isspace():i+=1;continue
  j=i
  if s[i]=='(':
   depth=0
   while j<len(s):
    depth+=(s[j]=='(')-(s[j]==')');j+=1
    if depth==0:break
  else:
   while j<len(s)-1 and not s[j].isspace():j+=1
  out.append(s[i:j]);i=j
 return out
def rvalue(r):
 t=parts(r);tag=t[0]
 if tag=='M.operand':return '(copy_safe _ refl)'
 if tag=='M.binary':return '(binary_safe _ _ _ _ refl refl)'
 if tag=='M.mul_add':return '(fused_safe _ _ _ _ _ refl refl refl)'
 if tag=='M.bit_cast':return '(bits_safe _ _ _ refl)'
 if tag=='M.truncating_cast':return '(truncate_safe _ _ _ refl)'
 if tag=='M.rounding_cast':return '(round_safe _ _ _ _ refl)'
 if tag=='M.unary':return '(unary_safe _ _ _ refl)'
 if tag=='M.intrinsic' and t[1].startswith('(M.black_box'):return '(box_safe _ _ refl)'
 if tag=='M.load' and parts(t[1])[0]=='M.deref':return '(load_safe _ _ refl)'
 raise ValueError(r[:100])
def stmt(s):
 if s=='M.unreachable':return 'unreachable_safe'
 t=parts(s);tag=t[0]
 if tag=='M.assign':return f'(writing _ _ {rvalue(t[2])})'
 if tag=='M.store' and parts(t[1])[0]=='M.deref':return '(storing _ _ _ refl refl)'
 if tag=='M.with_storage':return f'(allocating _ _ _ {body(t[3])})'
 if tag=='M.block':return f'(blocking _ {body(t[1])})'
 if tag=='M.loop':return f'(looping _ {body(t[1])})'
 if tag=='M.cond':return f'(branching _ _ _ refl {body(t[2])} {body(t[3])})'
 if tag=='M.exit':return '(exiting_safe _)'
 if tag=='M.return':return '(returning_safe _ refl)'
 if tag=='M.label':return '(marking _)'
 if tag=='M.abort':return '(aborting_safe _)'
 raise ValueError(s[:100])
def body(s):
 if s=='M.skip':return 'finish'
 t=parts(s);assert t[0]=='M.seq',s[:50]
 return f'(next _ _ {stmt(t[1])} {body(t[2])})'
proof=body(b)
ptr=collections.Counter(map(int,re.findall(r'\(M.with_storage (\d+) ',b)));reads=set(map(int,re.findall(r'\(M.copy (\d+)\)',b)))
dead=sorted(set(ptr)-reads)
print('globally unread',len(dead),'proof bytes',len(proof))
header='''-- SPDX-License-Identifier: LicenseRef-MITNC-1.0
from RattleDenotation.Context use Context
from FmaStoragePromotion.CompactWhole use compact
from FmaStoragePromotion.DeadProjection use copy_safe, binary_safe, fused_safe, unary_safe, bits_safe, truncate_safe, round_safe, box_safe, load_safe
from FmaStoragePromotion.DeadWhole use NoDeadBody, finish, next, writing, storing, allocating, branching, blocking, looping, exiting_safe, returning_safe, marking, aborting_safe, unreachable_safe
from std.Path use refl
'''
for i in (args.ids or dead):
 if not args.negative:assert i in dead
 header+=f'\npub dead_{i} : (ctx : Context) → NoDeadBody {i} (compact ctx).body\ndead_{i} ctx = {proof}\n'
args.output.write_text(header)
