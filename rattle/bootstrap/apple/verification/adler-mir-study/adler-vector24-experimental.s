.text
.p2align 2
.globl _adler_block
_adler_block:
movz w4,#26125
movk w4,#25,lsl #16
movz w5,#62303
movk w5,#15470,lsl #16
mov w10,#24
udiv w9,w3,w10
msub w3,w9,w10,w3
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
fmov d5,x13
fmov d26,x10
zip1 v5.2d,v5.2d,v26.2d
madd w11,w13,w6,w7
madd w10,w11,w6,w7
madd w12,w10,w6,w7
madd w13,w12,w6,w7
add x10,x10,x11,lsl #32
add x13,x13,x12,lsl #32
fmov d4,x13
fmov d26,x10
zip1 v4.2d,v4.2d,v26.2d
madd w11,w13,w6,w7
madd w10,w11,w6,w7
madd w12,w10,w6,w7
madd w13,w12,w6,w7
add x10,x10,x11,lsl #32
add x13,x13,x12,lsl #32
fmov d3,x13
fmov d26,x10
zip1 v3.2d,v3.2d,v26.2d
madd w11,w13,w6,w7
madd w10,w11,w6,w7
madd w12,w10,w6,w7
madd w13,w12,w6,w7
add x10,x10,x11,lsl #32
add x13,x13,x12,lsl #32
fmov d2,x13
fmov d26,x10
zip1 v2.2d,v2.2d,v26.2d
madd w11,w13,w6,w7
madd w10,w11,w6,w7
madd w12,w10,w6,w7
madd w13,w12,w6,w7
add x10,x10,x11,lsl #32
add x13,x13,x12,lsl #32
fmov d1,x13
fmov d26,x10
zip1 v1.2d,v1.2d,v26.2d
madd w11,w13,w6,w7
madd w10,w11,w6,w7
madd w12,w10,w6,w7
madd w13,w12,w6,w7
add x10,x10,x11,lsl #32
add x13,x13,x12,lsl #32
fmov d0,x13
fmov d26,x10
zip1 v0.2d,v0.2d,v26.2d
dup v6.4s,wzr
dup v7.4s,wzr
dup v16.4s,wzr
dup v17.4s,wzr
dup v18.4s,wzr
dup v19.4s,wzr
dup v20.4s,wzr
dup v21.4s,wzr
dup v22.4s,wzr
dup v23.4s,wzr
dup v24.4s,wzr
dup v25.4s,wzr
movz w6,#35937
movk w6,#4699,lsl #16
dup v26.4s,w6
movz w7,#40440
movk w7,#16198,lsl #16
dup v27.4s,w7
Lloop:
cmp w9,#2
b.lo Lsingle
Lpair:
mov v28.16b,v27.16b
mla v28.4s,v0.4s,v26.4s
add v20.4s,v20.4s,v6.4s
usra v6.4s,v28.4s,#24
mov v0.16b,v27.16b
mla v0.4s,v1.4s,v26.4s
add v21.4s,v21.4s,v7.4s
usra v7.4s,v0.4s,#24
mov v1.16b,v27.16b
mla v1.4s,v2.4s,v26.4s
add v22.4s,v22.4s,v16.4s
usra v16.4s,v1.4s,#24
mov v2.16b,v27.16b
mla v2.4s,v3.4s,v26.4s
add v23.4s,v23.4s,v17.4s
usra v17.4s,v2.4s,#24
mov v3.16b,v27.16b
mla v3.4s,v4.4s,v26.4s
add v24.4s,v24.4s,v18.4s
usra v18.4s,v3.4s,#24
mov v4.16b,v27.16b
mla v4.4s,v5.4s,v26.4s
add v25.4s,v25.4s,v19.4s
usra v19.4s,v4.4s,#24
mov v5.16b,v27.16b
mla v5.4s,v4.4s,v26.4s
add v25.4s,v25.4s,v19.4s
usra v19.4s,v5.4s,#24
mov v4.16b,v27.16b
mla v4.4s,v3.4s,v26.4s
add v24.4s,v24.4s,v18.4s
usra v18.4s,v4.4s,#24
mov v3.16b,v27.16b
mla v3.4s,v2.4s,v26.4s
add v23.4s,v23.4s,v17.4s
usra v17.4s,v3.4s,#24
mov v2.16b,v27.16b
mla v2.4s,v1.4s,v26.4s
add v22.4s,v22.4s,v16.4s
usra v16.4s,v2.4s,#24
mov v1.16b,v27.16b
mla v1.4s,v0.4s,v26.4s
add v21.4s,v21.4s,v7.4s
usra v7.4s,v1.4s,#24
mov v0.16b,v27.16b
mla v0.4s,v28.4s,v26.4s
add v20.4s,v20.4s,v6.4s
usra v6.4s,v0.4s,#24
sub w9,w9,#2
cmp w9,#2
b.hs Lpair
Lsingle:
cbz w9,Lreconstruct
mul v0.4s,v0.4s,v26.4s
add v0.4s,v0.4s,v27.4s
add v20.4s,v20.4s,v6.4s
usra v6.4s,v0.4s,#24
mul v1.4s,v1.4s,v26.4s
add v1.4s,v1.4s,v27.4s
add v21.4s,v21.4s,v7.4s
usra v7.4s,v1.4s,#24
mul v2.4s,v2.4s,v26.4s
add v2.4s,v2.4s,v27.4s
add v22.4s,v22.4s,v16.4s
usra v16.4s,v2.4s,#24
mul v3.4s,v3.4s,v26.4s
add v3.4s,v3.4s,v27.4s
add v23.4s,v23.4s,v17.4s
usra v17.4s,v3.4s,#24
mul v4.4s,v4.4s,v26.4s
add v4.4s,v4.4s,v27.4s
add v24.4s,v24.4s,v18.4s
usra v18.4s,v4.4s,#24
mul v5.4s,v5.4s,v26.4s
add v5.4s,v5.4s,v27.4s
add v25.4s,v25.4s,v19.4s
usra v19.4s,v5.4s,#24
Lreconstruct:
umov w0,v5.s[3]
add v20.4s,v20.4s,v21.4s
add v20.4s,v20.4s,v22.4s
add v20.4s,v20.4s,v23.4s
add v20.4s,v20.4s,v24.4s
add v20.4s,v20.4s,v25.4s
addv s26,v20.4s
umov w12,v26.s[0]
mov w13,#24
madd w2,w12,w13,w2
mul w8,w8,w1
madd w2,w8,w13,w2
dup v27.4s,wzr
add v27.4s,v27.4s,v6.4s
addv s26,v6.4s
umov w12,v26.s[0]
mov w13,#24
madd w2,w12,w13,w2
add w1,w1,w12
add v27.4s,v27.4s,v7.4s
addv s26,v7.4s
umov w12,v26.s[0]
mov w13,#20
madd w2,w12,w13,w2
add w1,w1,w12
add v27.4s,v27.4s,v16.4s
addv s26,v16.4s
umov w12,v26.s[0]
mov w13,#16
madd w2,w12,w13,w2
add w1,w1,w12
add v27.4s,v27.4s,v17.4s
addv s26,v17.4s
umov w12,v26.s[0]
mov w13,#12
madd w2,w12,w13,w2
add w1,w1,w12
add v27.4s,v27.4s,v18.4s
addv s26,v18.4s
umov w12,v26.s[0]
mov w13,#8
madd w2,w12,w13,w2
add w1,w1,w12
add v27.4s,v27.4s,v19.4s
addv s26,v19.4s
umov w12,v26.s[0]
mov w13,#4
madd w2,w12,w13,w2
add w1,w1,w12
umov w12,v27.s[1]
umov w13,v27.s[2]
umov w14,v27.s[3]
sub w2,w2,w12
sub w2,w2,w13,lsl #1
add w14,w14,w14,lsl #1
sub w2,w2,w14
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
