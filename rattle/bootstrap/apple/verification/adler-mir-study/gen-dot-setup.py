# SPDX-License-Identifier: LicenseRef-MITNC-1.0
import pathlib,sys
d=pathlib.Path(sys.argv[1]);base=(d/'dot32-proof.s').read_text();M=2**32;inv=pow(1664525,-1,M);ic=(-1013904223*inv)%M
def rev_aff(n):
 a,b=1,0
 for _ in range(n):a,b=a*inv%M,(b*inv+ic)%M
 return a,b
start=base.index('movz w6,#22725')
end=base.index('movz w6,#6273',start)
def generate(style):
 out=[]
 def e(*x):out.extend(x)
 def con32(r,x):
  e(f'movz w{r},#{x&65535}')
  if x>>16:e(f'movk w{r},#{x>>16},lsl #16')
 def con64(r,x):
  e(f'movz x{r},#{x&65535}')
  for j in range(1,4):
   if (x>>(16*j))&65535:e(f'movk x{r},#{(x>>(16*j))&65535},lsl #{16*j}')
 def vec(r,values,tmp=19):
  con64(10,values[0]+(values[1]<<32));con64(12,values[2]+(values[3]<<32));e(f'fmov d{r},x10',f'fmov d{tmp},x12',f'zip1 v{r}.2d,v{r}.2d,v{tmp}.2d')
 # Window coefficients order reverse3,reverse2,reverse1,identity.
 vec(20,[rev_aff(k)[0] for k in (3,2,1,0)]);vec(21,[rev_aff(k)[1] for k in (3,2,1,0)])
 if style=='stride':
  con32(6,rev_aff(4)[0]);con32(7,rev_aff(4)[1]);e('mov w11,w0')
  for j in reversed(range(8)):
   e('dup v16.4s,w11',f'mov v{j}.16b,v21.16b',f'mla v{j}.4s,v16.4s,v20.4s')
   if j:e('madd w11,w11,w6,w7')
 elif style=='stride_first':
  # Reverse jump starts before current vector arithmetic to reduce critical chain.
  con32(6,rev_aff(4)[0]);con32(7,rev_aff(4)[1]);e('mov w11,w0')
  for j in reversed(range(8)):
   e('dup v16.4s,w11')
   if j:e('madd w11,w11,w6,w7')
   e(f'mov v{j}.16b,v21.16b',f'mla v{j}.4s,v16.4s,v20.4s')
 elif style=='wide':
  vec(17,[rev_aff(k)[0] for k in (0,4,8,12)]);vec(18,[rev_aff(k)[1] for k in (0,4,8,12)])
  e('dup v16.4s,w0','mla v18.4s,v16.4s,v17.4s')
  con32(6,rev_aff(16)[0]);con32(7,rev_aff(16)[1]);e('dup v16.4s,w6','dup v17.4s,w7','mla v17.4s,v18.4s,v16.4s')
  for j in reversed(range(8)):
   k=7-j;v=18 if k<4 else 17;lane=k%4
   e(f'umov w11,v{v}.s[{lane}]','dup v16.4s,w11',f'mov v{j}.16b,v21.16b',f'mla v{j}.4s,v16.4s,v20.4s')
 else:raise ValueError()
 return base[:start]+'\n'.join(out)+'\n'+base[end:]
for style in ('stride','stride_first','wide'):(d/f'dotsetup-{style}.s').write_text(generate(style))
