# SPDX-License-Identifier: LicenseRef-MITNC-1.0
from pathlib import Path
import sys
M=2**32;mult=1664525;inc=1013904223
inv=pow(mult,-1,M); revinc=(-inc*inv)%M
def aff(k):
 a,b=1,0
 for _ in range(k):a,b=a*mult%M,(b*mult+inc)%M
 return a,b
def generate(W,mode='rotate',prior_split=True,prior_pos='before'):
 N=W//4;G=(N+3)//4;regs=list(range(8))+list(range(16,32));st=regs[:N];spare,tmp,vm,vi,vc=regs[N:N+5];r=regs[N+5:]
 totals=r[:G];weights=r[G:2*G];priors=r[2*G:2*G+(G if prior_split else 1)];assert len(priors)==(G if prior_split else 1)
 # Only one free physical generator register plus one UZP scratch.
 out=[]
 def e(*line):out.extend(line)
 def con32(w,k):e(f'movz w{w},#{k&65535}',f'movk w{w},#{(k>>16)&65535},lsl #16')
 def con64(x,k):
  e(f'movz x{x},#{k&65535}')
  for j in range(1,4):e(f'movk x{x},#{(k>>(16*j))&65535},lsl #{16*j}')
 def vec4(v,values):
  con64(10,values[0]+(values[1]<<32));con64(12,values[2]+(values[3]<<32))
  e(f'fmov d{v},x10',f'fmov d{tmp},x12',f'zip1 v{v}.2d,v{v}.2d,v{tmp}.2d')
 e('.text','.p2align 2','.globl _adler_block','_adler_block:')
 con32(4,mult);con32(5,inc)
 if W&(W-1)==0:e(f'lsr w9,w3,#{W.bit_length()-1}',f'sub w3,w3,w9,lsl #{W.bit_length()-1}')
 else:e(f'mov w10,#{W}','udiv w9,w3,w10','msub w3,w9,w10,w3')
 e('cbz w9,Ltail','mov w8,w9');con32(6,inv);con32(7,revinc);e('mov w11,w0')
 for j,v in reversed(list(enumerate(st))):
  e('madd w10,w11,w6,w7','madd w12,w10,w6,w7','madd w13,w12,w6,w7','add x10,x10,x11,lsl #32','add x13,x13,x12,lsl #32',f'fmov d{v},x13',f'fmov d{tmp},x10',f'zip1 v{v}.2d,v{v}.2d,v{tmp}.2d')
  if j:e('madd w11,w13,w6,w7')
 a,b=aff(W);con32(6,a);e(f'dup v{vm}.4s,w6');con32(7,b);e(f'dup v{vi}.4s,w7')
 con64(10,0x0102030401010101);e(f'fmov d{vc},x10')
 for v in totals+weights+priors:e(f'dup v{v}.4s,wzr')
 cur=st[:];free=spare
 def prior(k):e(f'add v{priors[k%len(priors)]}.4s,v{priors[k%len(priors)]}.4s,v{totals[k]}.4s')
 def reduce(k,vecs,buf):
  if len(vecs)==4:e(f'uzp2 v{buf}.16b,v{vecs[0]}.16b,v{vecs[1]}.16b',f'uzp2 v{tmp}.16b,v{vecs[2]}.16b,v{vecs[3]}.16b',f'uzp2 v{buf}.16b,v{buf}.16b,v{tmp}.16b')
  elif len(vecs)==2:e(f'uzp2 v{buf}.16b,v{vecs[0]}.16b,v{vecs[1]}.16b',f'dup v{tmp}.4s,wzr',f'uzp2 v{buf}.16b,v{buf}.16b,v{tmp}.16b')
  else:raise ValueError()
  if prior_pos=='dot':prior(k)
  e(f'udot v{totals[k]}.4s,v{buf}.16b,v{vc}.4b[0]',f'udot v{weights[k]}.4s,v{buf}.16b,v{vc}.4b[1]')
 def block(reverse=False,rotate=True):
  nonlocal cur,free
  for k in (reversed(range(G)) if reverse else range(G)):
   inds=list(range(k*4,min((k+1)*4,N)))
   if prior_pos=='before':prior(k)
   for j in (reversed(inds) if reverse else inds):
    v=cur[j]
    if rotate:
     e(f'mov v{free}.16b,v{vi}.16b',f'mla v{free}.4s,v{v}.4s,v{vm}.4s');cur[j],free=free,v
    else:e(f'mul v{v}.4s,v{v}.4s,v{vm}.4s',f'add v{v}.4s,v{v}.4s,v{vi}.4s')
   reduce(k,[cur[j] for j in inds],free)
 if mode=='rotate':
  e('cmp w9,#2','b.lo Lsingle','Lpair:');block(False,True);block(True,True);assert cur==st and free==spare
  e('sub w9,w9,#2','cmp w9,#2','b.hs Lpair','Lsingle:','cbz w9,Lreconstruct');block(False,False)
 else:
  e('Lloop:');block(False,False);e('subs w9,w9,#1','b.ne Lloop')
 e('Lreconstruct:',f'umov w0,v{st[-1]}.s[3]')
 # Apply per-lane positional correction: local 4..1 dot + group offset*total.
 for k in range(G):
  vals=[max(0,W-4*(4*k+j+1)) if 4*k+j<N else 0 for j in range(4)]
  vec4(vc,vals);e(f'mla v{weights[k]}.4s,v{totals[k]}.4s,v{vc}.4s')
 for rr in (priors,totals,weights):
  for v in rr[1:]:e(f'add v{rr[0]}.4s,v{rr[0]}.4s,v{v}.4s')
 e(f'addv s{tmp},v{priors[0]}.4s',f'umov w12,v{tmp}.s[0]',f'mov w13,#{W}','madd w2,w12,w13,w2','mul w8,w8,w1','madd w2,w8,w13,w2',f'addv s{tmp},v{weights[0]}.4s',f'umov w12,v{tmp}.s[0]','add w2,w2,w12',f'addv s{tmp},v{totals[0]}.4s',f'umov w12,v{tmp}.s[0]','add w1,w1,w12',
   'Ltail:','cbz w3,Lexit','Ltail_loop:','madd w0,w0,w4,w5','add w1,w1,w0,lsr #24','add w2,w2,w1','subs w3,w3,#1','b.ne Ltail_loop','Lexit:','mov w0,w2','ret')
 return '\n'.join(out)+'\n'
if __name__=='__main__':
 d=Path(sys.argv[1])
 for w in (32,40,48):
  for mode in ('rotate','inplace'):
   for split in ((False,True) if w!=48 else (False,)):
    for pos in ('before','dot'):
     (d/f'dotidx{w}-{mode}-{int(split)}-{pos}.s').write_text(generate(w,mode,split,pos))
