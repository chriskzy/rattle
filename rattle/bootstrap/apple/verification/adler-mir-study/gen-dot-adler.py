# SPDX-License-Identifier: LicenseRef-MITNC-1.0
from pathlib import Path
import sys
M=2**32;mult=1664525;inc=1013904223
inv=pow(mult,-1,M); revinc=(-inc*inv)%M
def affine(k):
    a,b=1,0
    for _ in range(k):a,b=a*mult%M,(b*mult+inc)%M
    return a,b
def generate(W,algo='tbl',phase=False):
    assert W in (16,32,48)
    regs=list(range(8))+list(range(16,32)); state=regs[:W//4]; rest=regs[W//4:]
    vm,vi,prior,total,weighted,idx,ones,buf,tmp=rest[:9]; wregs=rest[9:9+W//16]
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
    for v in (prior,total,weighted):e(f'dup v{v}.4s,wzr')
    vector(idx,[4*i+3 for i in range(16)]);e(f'movi v{ones}.16b,#1')
    for k,v in enumerate(wregs):vector(v,[W-16*k-i for i in range(16)])
    e('Lloop:',f'add v{prior}.4s,v{prior}.4s,v{total}.4s')
    if phase:
        for v in state:e(f'mul v{v}.4s,v{v}.4s,v{vm}.4s')
        for v in state:e(f'add v{v}.4s,v{v}.4s,v{vi}.4s')
    for k,vw in enumerate(wregs):
        group=state[k*4:k*4+4]
        if not phase:
            for v in group:e(f'mul v{v}.4s,v{v}.4s,v{vm}.4s',f'add v{v}.4s,v{v}.4s,v{vi}.4s')
        if algo=='tbl':
            e(f'tbl v{buf}.16b,{{'+','.join(f'v{v}.16b' for v in group)+f'}},v{idx}.16b')
        else:
            a,b,c,d=group;e(f'uzp2 v{buf}.16b,v{a}.16b,v{b}.16b',f'uzp2 v{tmp}.16b,v{c}.16b,v{d}.16b',f'uzp2 v{buf}.16b,v{buf}.16b,v{tmp}.16b')
        e(f'udot v{total}.4s,v{buf}.16b,v{ones}.16b',f'udot v{weighted}.4s,v{buf}.16b,v{vw}.16b')
    e('subs w9,w9,#1','b.ne Lloop',f'umov w0,v{state[-1]}.s[3]',f'addv s{tmp},v{prior}.4s',f'umov w12,v{tmp}.s[0]',f'mov w13,#{W}','madd w2,w12,w13,w2','mul w8,w8,w1','madd w2,w8,w13,w2',f'addv s{tmp},v{weighted}.4s',f'umov w12,v{tmp}.s[0]','add w2,w2,w12',f'addv s{tmp},v{total}.4s',f'umov w12,v{tmp}.s[0]','add w1,w1,w12',
      'Ltail:','cbz w3,Lexit','Ltail_loop:','madd w0,w0,w4,w5','add w1,w1,w0,lsr #24','add w2,w2,w1','subs w3,w3,#1','b.ne Ltail_loop','Lexit:','mov w0,w2','ret')
    return '\n'.join(lines)+'\n'
if __name__=='__main__':
    out=Path(sys.argv[1])
    for w in (16,32,48):
        for algo in ('tbl','uzp'):
            for phase in (False,True):
                (out/f'dot{w}-{algo}-{int(phase)}.s').write_text(generate(w,algo,phase))
