.text
.p2align 2
.globl _adler_block
_adler_block:
 movz w4,#0x660d
 movk w4,#0x19,lsl #16
 movz w5,#0xf35f
 movk w5,#0x3c6e,lsl #16
 lsr w9,w3,#2
 sub w3,w3,w9,lsl #2
 cbz w9,Ltail
 mov w8,w9
 movz w6,#0x58c5
 movk w6,#0xfee0,lsl #16
 movz w7,#0x0fe5
 movk w7,#0x25d6,lsl #16
 mov w12,w0
 madd w11,w0,w6,w7
 madd w10,w11,w6,w7
 madd w13,w10,w6,w7
 add x11,x11,x12,lsl #32
 add x13,x13,x10,lsl #32
 fmov d0,x13
 fmov d1,x11
 zip1 v0.2d,v0.2d,v1.2d
 dup v1.4s,wzr
 dup v2.4s,wzr
 movz w6,#0xe791
 movk w6,#0x979,lsl #16
 dup v3.4s,w6
 movz w7,#0x5334
 movk w7,#0xaaf9,lsl #16
 dup v4.4s,w7
Lloop:
 mul v0.4s,v0.4s,v3.4s
 add v0.4s,v0.4s,v4.4s
 add v2.4s,v2.4s,v1.4s
 usra v1.4s,v0.4s,#24
 subs w9,w9,#1
 b.ne Lloop
 umov w0,v0.s[3]
 umov w6,v1.s[0]
 umov w7,v1.s[1]
 umov w10,v1.s[2]
 umov w11,v1.s[3]
 umov w12,v2.s[0]
 umov w13,v2.s[1]
 umov w14,v2.s[2]
 umov w15,v2.s[3]
 add w12,w12,w13
 add w14,w14,w15
 add w12,w12,w14
 add w2,w2,w12,lsl #2
 mul w8,w8,w1
 add w2,w2,w8,lsl #2
 add w2,w2,w6,lsl #2
 add w13,w7,w7,lsl #1
 add w2,w2,w13
 add w2,w2,w10,lsl #1
 add w2,w2,w11
 add w6,w6,w7
 add w10,w10,w11
 add w6,w6,w10
 add w1,w1,w6
Ltail:
 cbz w3,Lexit
Ltail_loop:
 madd w0,w0,w4,w5
 add w1,w1,w0,lsr #24
 add w2,w2,w1
 subs w3,w3,#1
 b.ne Ltail_loop
Lexit:
 mov w0,w2
 ret
