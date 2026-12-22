# SPDX-License-Identifier: LicenseRef-MITNC-1.0
import pathlib,sys
d=pathlib.Path(sys.argv[1]);base=(d/'dot32-proof.s').read_text();M=2**32;inv=pow(1664525,-1,M);ic=(-1013904223*inv)%M
def rev_aff(n):
 a,b=1,0
 for _ in range(n):a,b=a*inv%M,(b*inv+ic)%M
 return a,b
start=base.index('movz w6,#22725');end=base.index('movz w6,#6273',start)
def generate(style,op):
 out=[]
 def e(*x):out.extend(x)
 def con32(r,x):
  e(f'movz w{r},#{x&65535}')
  if x>>16:e(f'movk w{r},#{x>>16},lsl #16')
 def constants(k,vm,vi):
  a,b=rev_aff(k);con32(6,a);con32(7,b);e(f'dup v{vm}.4s,w6',f'dup v{vi}.4s,w7')
 def advance(dst,src,kvm,kvi):
  if op=='mla':e(f'mov v{dst}.16b,v{kvi}.16b',f'mla v{dst}.4s,v{src}.4s,v{kvm}.4s')
  else:e(f'mul v{dst}.4s,v{src}.4s,v{kvm}.4s',f'add v{dst}.4s,v{dst}.4s,v{kvi}.4s')
 con32(6,inv);con32(7,ic);e('mov w11,w0','madd w10,w11,w6,w7','madd w12,w10,w6,w7','madd w13,w12,w6,w7','add x10,x10,x11,lsl #32','add x13,x13,x12,lsl #32','fmov d7,x13','fmov d16,x10','zip1 v7.2d,v7.2d,v16.2d')
 constants(4,20,21)
 if style=='chain':
  for j in reversed(range(7)):advance(j,j+1,20,21)
 elif style=='split':
  constants(16,22,23);advance(3,7,22,23)
  for i in (6,5,4):advance(i,i+1,20,21);advance(i-4,i-3,20,21)
 elif style=='tree':
  constants(8,22,23);advance(5,7,22,23)
  constants(16,16,17);advance(3,7,16,17);advance(1,3,22,23)
  for i in (6,4,2,0):advance(i,i+1,20,21)
 else:raise ValueError()
 return base[:start]+'\n'.join(out)+'\n'+base[end:]
for style in ('chain','split','tree'):
 for op in ('mla','mul'):(d/f'dotwindow-{style}-{op}.s').write_text(generate(style,op))
