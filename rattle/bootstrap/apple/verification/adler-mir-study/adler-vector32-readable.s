// SPDX-License-Identifier: LicenseRef-MITNC-1.0
.text
.p2align 2
.globl _adler_block
_adler_block:
movz w4,#26125
movk w4,#25,lsl #16
movz w5,#62303
movk w5,#15470,lsl #16
lsr w9,w3,#5
sub w3,w3,w9,lsl #5
cbz w9,Ltail
mov w8,w9
movz w6,#22725
movk w6,#65248,lsl #16
movz w7,#4069
movk w7,#9686,lsl #16
mov w11,w0
madd w10,w11,w6,w7
madd w12,w10,w6,w7
madd w13,w12,w6,w7
add x10,x10,x11,lsl #32
add x13,x13,x12,lsl #32
fmov d7,x13
fmov d16,x10
zip1 v7.2d,v7.2d,v16.2d
madd w11,w13,w6,w7
madd w10,w11,w6,w7
madd w12,w10,w6,w7
madd w13,w12,w6,w7
add x10,x10,x11,lsl #32
add x13,x13,x12,lsl #32
fmov d6,x13
fmov d16,x10
zip1 v6.2d,v6.2d,v16.2d
madd w11,w13,w6,w7
madd w10,w11,w6,w7
madd w12,w10,w6,w7
madd w13,w12,w6,w7
add x10,x10,x11,lsl #32
add x13,x13,x12,lsl #32
fmov d5,x13
fmov d16,x10
zip1 v5.2d,v5.2d,v16.2d
madd w11,w13,w6,w7
madd w10,w11,w6,w7
madd w12,w10,w6,w7
madd w13,w12,w6,w7
add x10,x10,x11,lsl #32
add x13,x13,x12,lsl #32
fmov d4,x13
fmov d16,x10
zip1 v4.2d,v4.2d,v16.2d
madd w11,w13,w6,w7
madd w10,w11,w6,w7
madd w12,w10,w6,w7
madd w13,w12,w6,w7
add x10,x10,x11,lsl #32
add x13,x13,x12,lsl #32
fmov d3,x13
fmov d16,x10
zip1 v3.2d,v3.2d,v16.2d
madd w11,w13,w6,w7
madd w10,w11,w6,w7
madd w12,w10,w6,w7
madd w13,w12,w6,w7
add x10,x10,x11,lsl #32
add x13,x13,x12,lsl #32
fmov d2,x13
fmov d16,x10
zip1 v2.2d,v2.2d,v16.2d
madd w11,w13,w6,w7
madd w10,w11,w6,w7
madd w12,w10,w6,w7
madd w13,w12,w6,w7
add x10,x10,x11,lsl #32
add x13,x13,x12,lsl #32
fmov d1,x13
fmov d16,x10
zip1 v1.2d,v1.2d,v16.2d
madd w11,w13,w6,w7
madd w10,w11,w6,w7
madd w12,w10,w6,w7
madd w13,w12,w6,w7
add x10,x10,x11,lsl #32
add x13,x13,x12,lsl #32
fmov d0,x13
fmov d16,x10
zip1 v0.2d,v0.2d,v16.2d
movz w6,#6273
movk w6,#10166,lsl #16
dup v20.4s,w6
movz w7,#48288
movk w7,#1451,lsl #16
dup v21.4s,w7
dup v26.4s,wzr
dup v27.4s,wzr
dup v24.4s,wzr
dup v25.4s,wzr
dup v28.4s,wzr
dup v29.4s,wzr
mov w10,#1
dup v23.16b,w10
movz x10,#7968
movk x10,#7454,lsl #16
movk x10,#6940,lsl #32
movk x10,#6426,lsl #48
movz x12,#5912
movk x12,#5398,lsl #16
movk x12,#4884,lsl #32
movk x12,#4370,lsl #48
fmov d30,x10
fmov d16,x12
zip1 v30.2d,v30.2d,v16.2d
movz x10,#3856
movk x10,#3342,lsl #16
movk x10,#2828,lsl #32
movk x10,#2314,lsl #48
movz x12,#1800
movk x12,#1286,lsl #16
movk x12,#772,lsl #32
movk x12,#258,lsl #48
fmov d31,x10
fmov d16,x12
zip1 v31.2d,v31.2d,v16.2d
cmp w9,#2
b.lo Lsingle
Lpair:
add v26.4s,v26.4s,v24.4s
add v27.4s,v27.4s,v25.4s
mov v16.16b,v21.16b
mov v17.16b,v21.16b
mov v18.16b,v21.16b
mov v19.16b,v21.16b
mla v16.4s,v0.4s,v20.4s
mla v17.4s,v1.4s,v20.4s
mla v18.4s,v2.4s,v20.4s
mla v19.4s,v3.4s,v20.4s
uzp2 v0.16b,v16.16b,v17.16b
uzp2 v1.16b,v18.16b,v19.16b
uzp2 v0.16b,v0.16b,v1.16b
udot v24.4s,v0.16b,v23.16b
udot v28.4s,v0.16b,v30.16b
mov v0.16b,v21.16b
mov v1.16b,v21.16b
mov v2.16b,v21.16b
mov v3.16b,v21.16b
mla v0.4s,v4.4s,v20.4s
mla v1.4s,v5.4s,v20.4s
mla v2.4s,v6.4s,v20.4s
mla v3.4s,v7.4s,v20.4s
uzp2 v4.16b,v0.16b,v1.16b
uzp2 v5.16b,v2.16b,v3.16b
uzp2 v4.16b,v4.16b,v5.16b
udot v25.4s,v4.16b,v23.16b
udot v29.4s,v4.16b,v31.16b
add v26.4s,v26.4s,v24.4s
add v27.4s,v27.4s,v25.4s
mov v4.16b,v21.16b
mov v5.16b,v21.16b
mov v6.16b,v21.16b
mov v7.16b,v21.16b
mla v4.4s,v0.4s,v20.4s
mla v5.4s,v1.4s,v20.4s
mla v6.4s,v2.4s,v20.4s
mla v7.4s,v3.4s,v20.4s
uzp2 v0.16b,v4.16b,v5.16b
uzp2 v1.16b,v6.16b,v7.16b
uzp2 v0.16b,v0.16b,v1.16b
udot v25.4s,v0.16b,v23.16b
udot v29.4s,v0.16b,v31.16b
mov v0.16b,v21.16b
mov v1.16b,v21.16b
mov v2.16b,v21.16b
mov v3.16b,v21.16b
mla v0.4s,v16.4s,v20.4s
mla v1.4s,v17.4s,v20.4s
mla v2.4s,v18.4s,v20.4s
mla v3.4s,v19.4s,v20.4s
uzp2 v16.16b,v0.16b,v1.16b
uzp2 v17.16b,v2.16b,v3.16b
uzp2 v16.16b,v16.16b,v17.16b
udot v24.4s,v16.16b,v23.16b
udot v28.4s,v16.16b,v30.16b
sub w9,w9,#2
cmp w9,#2
b.hs Lpair
Lsingle:
cbz w9,Lreconstruct
add v26.4s,v26.4s,v24.4s
add v27.4s,v27.4s,v25.4s
mul v0.4s,v0.4s,v20.4s
add v0.4s,v0.4s,v21.4s
mul v1.4s,v1.4s,v20.4s
add v1.4s,v1.4s,v21.4s
mul v2.4s,v2.4s,v20.4s
add v2.4s,v2.4s,v21.4s
mul v3.4s,v3.4s,v20.4s
add v3.4s,v3.4s,v21.4s
uzp2 v16.16b,v0.16b,v1.16b
uzp2 v17.16b,v2.16b,v3.16b
uzp2 v16.16b,v16.16b,v17.16b
udot v24.4s,v16.16b,v23.16b
udot v28.4s,v16.16b,v30.16b
mul v4.4s,v4.4s,v20.4s
add v4.4s,v4.4s,v21.4s
mul v5.4s,v5.4s,v20.4s
add v5.4s,v5.4s,v21.4s
mul v6.4s,v6.4s,v20.4s
add v6.4s,v6.4s,v21.4s
mul v7.4s,v7.4s,v20.4s
add v7.4s,v7.4s,v21.4s
uzp2 v16.16b,v4.16b,v5.16b
uzp2 v17.16b,v6.16b,v7.16b
uzp2 v16.16b,v16.16b,v17.16b
udot v25.4s,v16.16b,v23.16b
udot v29.4s,v16.16b,v31.16b
Lreconstruct:
add v26.4s,v26.4s,v27.4s
add v24.4s,v24.4s,v25.4s
add v28.4s,v28.4s,v29.4s
umov w0,v7.s[3]
addv s16,v26.4s
umov w12,v16.s[0]
mov w13,#32
madd w2,w12,w13,w2
mul w8,w8,w1
madd w2,w8,w13,w2
addv s16,v28.4s
umov w12,v16.s[0]
add w2,w2,w12
addv s16,v24.4s
umov w12,v16.s[0]
add w1,w1,w12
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
