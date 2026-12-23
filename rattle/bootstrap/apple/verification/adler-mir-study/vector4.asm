
vector4-proof.o:	file format mach-o arm64

Disassembly of section __TEXT,__text:

0000000000000000 <ltmp0>:
       0: 528cc1a4     	mov	w4, #0x660d             ; =26125
       4: 72a00324     	movk	w4, #0x19, lsl #16
       8: 529e6be5     	mov	w5, #0xf35f             ; =62303
       c: 72a78dc5     	movk	w5, #0x3c6e, lsl #16
      10: 53027c69     	lsr	w9, w3, #2
      14: 4b090863     	sub	w3, w3, w9, lsl #2
      18: 340006a9     	cbz	w9, 0xec <ltmp0+0xec>
      1c: 2a0903e8     	mov	w8, w9
      20: 528b18a6     	mov	w6, #0x58c5             ; =22725
      24: 72bfdc06     	movk	w6, #0xfee0, lsl #16
      28: 5281fca7     	mov	w7, #0xfe5              ; =4069
      2c: 72a4bac7     	movk	w7, #0x25d6, lsl #16
      30: 2a0003ec     	mov	w12, w0
      34: 1b061c0b     	madd	w11, w0, w6, w7
      38: 1b061d6a     	madd	w10, w11, w6, w7
      3c: 1b061d4d     	madd	w13, w10, w6, w7
      40: 8b0c816b     	add	x11, x11, x12, lsl #32
      44: 8b0a81ad     	add	x13, x13, x10, lsl #32
      48: 9e6701a0     	fmov	d0, x13
      4c: 9e670161     	fmov	d1, x11
      50: 4ec13800     	zip1.2d	v0, v0, v1
      54: 4e040fe1     	dup.4s	v1, wzr
      58: 4e040fe2     	dup.4s	v2, wzr
      5c: 529cf226     	mov	w6, #0xe791             ; =59281
      60: 72a12f26     	movk	w6, #0x979, lsl #16
      64: 4e040cc3     	dup.4s	v3, w6
      68: 528a6687     	mov	w7, #0x5334             ; =21300
      6c: 72b55f27     	movk	w7, #0xaaf9, lsl #16
      70: 4e040ce4     	dup.4s	v4, w7
      74: 4ea39c00     	mul.4s	v0, v0, v3
      78: 4ea48400     	add.4s	v0, v0, v4
      7c: 4ea18442     	add.4s	v2, v2, v1
      80: 6f281401     	usra.4s	v1, v0, #0x18
      84: 71000529     	subs	w9, w9, #0x1
      88: 54ffff61     	b.ne	0x74 <ltmp0+0x74>
      8c: 0e1c3c00     	mov.s	w0, v0[3]
      90: 0e043c26     	mov.s	w6, v1[0]
      94: 0e0c3c27     	mov.s	w7, v1[1]
      98: 0e143c2a     	mov.s	w10, v1[2]
      9c: 0e1c3c2b     	mov.s	w11, v1[3]
      a0: 0e043c4c     	mov.s	w12, v2[0]
      a4: 0e0c3c4d     	mov.s	w13, v2[1]
      a8: 0e143c4e     	mov.s	w14, v2[2]
      ac: 0e1c3c4f     	mov.s	w15, v2[3]
      b0: 0b0d018c     	add	w12, w12, w13
      b4: 0b0f01ce     	add	w14, w14, w15
      b8: 0b0e018c     	add	w12, w12, w14
      bc: 0b0c0842     	add	w2, w2, w12, lsl #2
      c0: 1b017d08     	mul	w8, w8, w1
      c4: 0b080842     	add	w2, w2, w8, lsl #2
      c8: 0b060842     	add	w2, w2, w6, lsl #2
      cc: 0b0704ed     	add	w13, w7, w7, lsl #1
      d0: 0b0d0042     	add	w2, w2, w13
      d4: 0b0a0442     	add	w2, w2, w10, lsl #1
      d8: 0b0b0042     	add	w2, w2, w11
      dc: 0b0700c6     	add	w6, w6, w7
      e0: 0b0b014a     	add	w10, w10, w11
      e4: 0b0a00c6     	add	w6, w6, w10
      e8: 0b060021     	add	w1, w1, w6
      ec: 340000c3     	cbz	w3, 0x104 <ltmp0+0x104>
      f0: 1b041400     	madd	w0, w0, w4, w5
      f4: 0b406021     	add	w1, w1, w0, lsr #24
      f8: 0b010042     	add	w2, w2, w1
      fc: 71000463     	subs	w3, w3, #0x1
     100: 54ffff81     	b.ne	0xf0 <ltmp0+0xf0>
     104: 2a0203e0     	mov	w0, w2
     108: d65f03c0     	ret
