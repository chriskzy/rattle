# SPDX-License-Identifier: LicenseRef-MITNC-1.0
from pathlib import Path
m=1664525;c=1013904223;M=2**32
inv=pow(m,-1,M); ic=(-c*inv)%M
def aff(k):
 a,b=1,0
 for _ in range(k):a,b=(a*m)%M,(b*m+c)%M
 return a,b
def gen(W,P,schedule):
 N=W//4; regs=list(range(8))+list(range(16,32))
 st=regs[:N];su=regs[N:2*N];pr=regs[2*N:2*N+P];vm,vi=regs[2*N+P:2*N+P+2];assert vi<=31
 out=[]
 def emit(*xs):out.extend(xs)
 def const(r,c):emit(f'movz w{r},#{c&65535}',f'movk w{r},#{c>>16},lsl #16')
 emit('.text','.p2align 2','.globl _adler_block','_adler_block:')
 const(4,m);const(5,c)
 if W&(W-1)==0:
  sh=W.bit_length()-1;emit(f'lsr w9,w3,#{sh}',f'and w3,w3,#{W-1}')
 else:emit(f'mov w10,#{W}', 'udiv w9,w3,w10', 'msub w3,w9,w10,w3')
 emit('cbz w9,Ltail','mov w8,w9')
 const(6,inv);const(7,ic);emit('mov w11,w0')
 for j in reversed(range(N)):
  emit('madd w10,w11,w6,w7','madd w12,w10,w6,w7','madd w13,w12,w6,w7',
       'add x10,x10,x11,lsl #32','add x13,x13,x12,lsl #32',
       f'fmov d{st[j]},x13',f'fmov d{vm},x10',f'zip1 v{st[j]}.2d,v{st[j]}.2d,v{vm}.2d')
  if j>0:emit('madd w11,w13,w6,w7')
 for r in su+pr:emit(f'dup v{r}.4s,wzr')
 mm,cc=aff(W);const(6,mm);emit(f'dup v{vm}.4s,w6');const(7,cc);emit(f'dup v{vi}.4s,w7');emit('Lloop:')
 if schedule=='pair':
  free=regs[2*N+P+2]
  emit('cmp w9,#2','b.lo Lsingle','Lpair:')
  curr=list(st)
  for order in (range(N),reversed(range(N))):
   for j in order:
    old=curr[j];emit(f'mov v{free}.16b,v{vi}.16b',f'mla v{free}.4s,v{old}.4s,v{vm}.4s',f'add v{pr[j%P]}.4s,v{pr[j%P]}.4s,v{su[j]}.4s',f'usra v{su[j]}.4s,v{free}.4s,#24');curr[j],free=free,old
  assert curr==st
  emit('sub w9,w9,#2','cmp w9,#2','b.hs Lpair','Lsingle:','cbz w9,Lreconstruct')
  for j in range(N):emit(f'mul v{st[j]}.4s,v{st[j]}.4s,v{vm}.4s',f'add v{st[j]}.4s,v{st[j]}.4s,v{vi}.4s',f'add v{pr[j%P]}.4s,v{pr[j%P]}.4s,v{su[j]}.4s',f'usra v{su[j]}.4s,v{st[j]}.4s,#24')
  emit('Lreconstruct:',f'umov w0,v{st[-1]}.s[3]')
 else:
  for j in range(N):
   if schedule=='phase':emit(f'mul v{st[j]}.4s,v{st[j]}.4s,v{vm}.4s')
   else:emit(f'mul v{st[j]}.4s,v{st[j]}.4s,v{vm}.4s',f'add v{st[j]}.4s,v{st[j]}.4s,v{vi}.4s',f'add v{pr[j%P]}.4s,v{pr[j%P]}.4s,v{su[j]}.4s',f'usra v{su[j]}.4s,v{st[j]}.4s,#24')
  if schedule=='phase':
   for j in range(N):emit(f'add v{st[j]}.4s,v{st[j]}.4s,v{vi}.4s',f'add v{pr[j%P]}.4s,v{pr[j%P]}.4s,v{su[j]}.4s')
   for j in range(N):emit(f'usra v{su[j]}.4s,v{st[j]}.4s,#24')
  emit('subs w9,w9,#1','b.ne Lloop',f'umov w0,v{st[-1]}.s[3]')
 # reduce prior vectors in place and sum
 for r in pr[1:]:emit(f'add v{pr[0]}.4s,v{pr[0]}.4s,v{r}.4s')
 emit(f'addv s{vm},v{pr[0]}.4s',f'umov w12,v{vm}.s[0]')
 if W&(W-1)==0:emit(f'add w2,w2,w12,lsl #{W.bit_length()-1}', 'mul w8,w8,w1', f'add w2,w2,w8,lsl #{W.bit_length()-1}')
 else:emit(f'mov w13,#{W}','madd w2,w12,w13,w2','mul w8,w8,w1','madd w2,w8,w13,w2')
 # total vector vVi = sum across all sum vectors; weighted scalar group sum
 emit(f'dup v{vi}.4s,wzr')
 for j,r in enumerate(su):
  emit(f'add v{vi}.4s,v{vi}.4s,v{r}.4s',f'addv s{vm},v{r}.4s',f'umov w12,v{vm}.s[0]',f'mov w13,#{W-j*4}','madd w2,w12,w13,w2','add w1,w1,w12')
 # weighted correction – sum lane i * total_i, i=1..3
 emit(f'umov w12,v{vi}.s[1]',f'umov w13,v{vi}.s[2]',f'umov w14,v{vi}.s[3]','sub w2,w2,w12','sub w2,w2,w13,lsl #1','add w14,w14,w14,lsl #1','sub w2,w2,w14')
 emit('Ltail:','cbz w3,Lexit','Ltail_loop:','madd w0,w0,w4,w5','add w1,w1,w0,lsr #24','add w2,w2,w1','subs w3,w3,#1','b.ne Ltail_loop','Lexit:','mov w0,w2','ret')
 return '\n'.join(out)+'\n'
Path('vec24-proof.s').write_text(gen(24,6,'pair'))
