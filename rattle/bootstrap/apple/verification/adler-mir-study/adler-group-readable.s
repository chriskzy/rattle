.text
.globl _adler_block
.p2align 2
_adler_block:
 mov w3,w3
 movz w4,#0x660d
 movk w4,#0x19,lsl #16
 movz w5,#0xf35f
 movk w5,#0x3c6e,lsl #16
 movz w6,#0x5ca9
 movk w6,#0x1738,lsl #16
 movz w7,#0x2932
 movk w7,#0x4750,lsl #16
 movz w8,#0xa95
 movk w8,#0xaf49,lsl #16
 movz w9,#0xf6e9
 movk w9,#0xd1cc,lsl #16
 movz w10,#0xe791
 movk w10,#0x979,lsl #16
 movz w11,#0x5334
 movk w11,#0xaaf9,lsl #16
Lgroup:
 movz w12,#4
 cmp w3,w12
 b.lo Ltail
 madd w12,w0,w4,w5
 madd w13,w0,w6,w7
 madd w14,w0,w8,w9
 madd w0,w0,w10,w11
 lsr w13,w13,#24
 lsr w14,w14,#24
 lsr w15,w0,#24
 add w12,w1,w12,lsr #24
 add w1,w13,w13,lsl #1
 add w2,w15,w2
 add w2,w2,w1
 add w2,w2,w14,lsl #1
 add w2,w2,w12,lsl #2
 add w12,w12,w13
 add w15,w14,w15
 add w1,w12,w15
 sub w3,w3,#4
 b Lgroup
Ltail:
 cmp w3,wzr
 b.eq Lexit
 madd w0,w0,w4,w5
 add w1,w1,w0,lsr #24
 add w2,w1,w2
 sub w3,w3,#1
 b Ltail
Lexit:
 mov w0,w2
 ret
