# SPDX-License-Identifier: LicenseRef-MITNC-1.0
from pathlib import Path
import sys
M=2**32;mult=1664525;inc=1013904223
inv=pow(mult,-1,M); revinc=(-inc*inv)%M
def affine(k):
    a,b=1,0
    for _ in range(k):a,b=a*mult%M,(b*mult+inc)%M
    return a,b
def generate(W,algo='tbl',phase=False,split='all'):
    assert W in (16,32)
    regs=list(range(8))+list(range(16,32)); state=regs[:W//4]; free=regs[W//4:W//4+4]; rest=regs[W//4+4:]
    vm,vi,idx,ones=rest[:4]; curs=4
    G=W//16
    count=G if 't' in split else 1; totals=rest[curs:curs+count];curs+=count
    count=G if 'p' in split else 1; priors=rest[curs:curs+count];curs+=count
    count=G if 'w' in split else 1; weighteds=rest[curs:curs+count];curs+=count
    wregs=rest[curs:curs+G];tmp=free[0]
    prior,total,weighted=priors[0],totals[0],weighteds[0]
    assert len(wregs)==W//16
    lines=[]
    def e(*x):lines.extend(x)
    def const(w,k):e(f'movz w{w},#{k&65535}',f'movk w{w},#{(k>>16)&65535},lsl #16')
    def u64(x,v):
        e(f'movz x{x},#{v&65535}')
        for j in range(1,4):e(f'movk x{x},#{(v>>(16*j))&65535},lsl #{16*j}')
    def vector(v,bytes_):
        u64(10,int.from_bytes(bytes(bytes_[:8]),'little'));u64(12,int.from_bytes(bytes(bytes_[8:]),'little'))
        e(f'fmov d{v},x10',f'fmov d{tmp},x12',f'zip1 v{v}.2d,v{v}.2d,v{tmp}.2d')
    e('.text','.p2align 2','.globl _adler_block','_adler_block:')
    const(4,mult);const(5,inc)
    if W&(W-1)==0:e(f'lsr w9,w3,#{W.bit_length()-1}',f'and w3,w3,#{W-1}')
    else:e(f'mov w10,#{W}','udiv w9,w3,w10','msub w3,w9,w10,w3')
    e('cbz w9,Ltail','mov w8,w9')
    const(6,inv);const(7,revinc);e('mov w11,w0')
    for j,v in reversed(list(enumerate(state))):
        e('madd w10,w11,w6,w7','madd w12,w10,w6,w7','madd w13,w12,w6,w7','add x10,x10,x11,lsl #32','add x13,x13,x12,lsl #32',f'fmov d{v},x13',f'fmov d{tmp},x10',f'zip1 v{v}.2d,v{v}.2d,v{tmp}.2d')
        if j:e('madd w11,w13,w6,w7')
    mm,cc=affine(W);const(6,mm);e(f'dup v{vm}.4s,w6');const(7,cc);e(f'dup v{vi}.4s,w7')
    for v in priors+totals+weighteds:e(f'dup v{v}.4s,wzr')
    vector(idx,[4*i+3 for i in range(16)]);e(f'movi v{ones}.16b,#1')
    for k,v in enumerate(wregs):vector(v,[W-16*k-i for i in range(16)])
    e('cmp w9,#2','b.lo Lsingle','Lpair:')
    curr=[state[k:k+4] for k in range(0,len(state),4)]; spare=free
    def reduce(group,buf,tmp,k):
        if algo=='tbl':
            e(f'tbl v{buf}.16b,{{'+','.join(f'v{v}.16b' for v in group)+f'}},v{idx}.16b')
        else:
            a,b,c,d=group;e(f'uzp2 v{buf}.16b,v{a}.16b,v{b}.16b',f'uzp2 v{tmp}.16b,v{c}.16b,v{d}.16b',f'uzp2 v{buf}.16b,v{buf}.16b,v{tmp}.16b')
        e(f'udot v{totals[k%len(totals)]}.4s,v{buf}.16b,v{ones}.16b',f'udot v{weighteds[k%len(weighteds)]}.4s,v{buf}.16b,v{wregs[k]}.16b')
    for order in (range(len(curr)),reversed(range(len(curr)))):
        for j,t in enumerate(totals):e(f'add v{priors[j%len(priors)]}.4s,v{priors[j%len(priors)]}.4s,v{t}.4s')
        for k in order:
            old=curr[k];new=spare
            if phase:
                for v in new:e(f'mov v{v}.16b,v{vi}.16b')
                for v,x in zip(new,old):e(f'mla v{v}.4s,v{x}.4s,v{vm}.4s')
            else:
                for v,x in zip(new,old):e(f'mov v{v}.16b,v{vi}.16b',f'mla v{v}.4s,v{x}.4s,v{vm}.4s')
            reduce(new,old[0],old[1],k);curr[k],spare=new,old
    assert [v for bank in curr for v in bank]==state and spare==free
    e('sub w9,w9,#2','cmp w9,#2','b.hs Lpair','Lsingle:','cbz w9,Lreconstruct')
    for j,t in enumerate(totals):e(f'add v{priors[j%len(priors)]}.4s,v{priors[j%len(priors)]}.4s,v{t}.4s')
    for k,group in enumerate(curr):
        for v in group:e(f'mul v{v}.4s,v{v}.4s,v{vm}.4s',f'add v{v}.4s,v{v}.4s,v{vi}.4s')
        reduce(group,free[0],free[1],k)
    e('Lreconstruct:')
    for group in (priors,totals,weighteds):
        for v in group[1:]:e(f'add v{group[0]}.4s,v{group[0]}.4s,v{v}.4s')
    e(f'umov w0,v{state[-1]}.s[3]',f'addv s{tmp},v{prior}.4s',f'umov w12,v{tmp}.s[0]',f'mov w13,#{W}','madd w2,w12,w13,w2','mul w8,w8,w1','madd w2,w8,w13,w2',f'addv s{tmp},v{weighted}.4s',f'umov w12,v{tmp}.s[0]','add w2,w2,w12',f'addv s{tmp},v{total}.4s',f'umov w12,v{tmp}.s[0]','add w1,w1,w12',
      'Ltail:','cbz w3,Lexit','Ltail_loop:','madd w0,w0,w4,w5','add w1,w1,w0,lsr #24','add w2,w2,w1','subs w3,w3,#1','b.ne Ltail_loop','Lexit:','mov w0,w2','ret')
    return '\n'.join(lines)+'\n'
if __name__=='__main__':
    out=Path(sys.argv[1])
    for w in (32,):
        for algo in ('tbl','uzp'):
            for phase in (False,True):
                for split in ('t','w','tw','tp','tpw'):
                    (out/f'dotsplit{w}-{algo}-{int(phase)}-{split}.s').write_text(generate(w,algo,phase,split))
