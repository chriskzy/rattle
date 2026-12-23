
/tmp/rattled-adler-mir.JbWlxJ/group-words.o:	file format mach-o arm64

Disassembly of section __TEXT,__text:

0000000000000000 <ltmp0>:
       0: 2a0303e3     	mov	w3, w3
       4: 528cc1a4     	mov	w4, #0x660d             ; =26125
       8: 72a00324     	movk	w4, #0x19, lsl #16
       c: 529e6be5     	mov	w5, #0xf35f             ; =62303
      10: 72a78dc5     	movk	w5, #0x3c6e, lsl #16
      14: 528b9526     	mov	w6, #0x5ca9             ; =23721
      18: 72a2e706     	movk	w6, #0x1738, lsl #16
      1c: 52852647     	mov	w7, #0x2932             ; =10546
      20: 72a8ea07     	movk	w7, #0x4750, lsl #16
      24: 528152a8     	mov	w8, #0xa95              ; =2709
      28: 72b5e928     	movk	w8, #0xaf49, lsl #16
      2c: 529edd29     	mov	w9, #0xf6e9             ; =63209
      30: 72ba3989     	movk	w9, #0xd1cc, lsl #16
      34: 529cf22a     	mov	w10, #0xe791            ; =59281
      38: 72a12f2a     	movk	w10, #0x979, lsl #16
      3c: 528a668b     	mov	w11, #0x5334            ; =21300
      40: 72b55f2b     	movk	w11, #0xaaf9, lsl #16
      44: 5280008c     	mov	w12, #0x4               ; =4
      48: 6b0c007f     	cmp	w3, w12
      4c: 54000263     	b.lo	0x98 <ltmp0+0x98>
      50: 1b04140c     	madd	w12, w0, w4, w5
      54: 1b061c0d     	madd	w13, w0, w6, w7
      58: 1b08240e     	madd	w14, w0, w8, w9
      5c: 1b0a2c00     	madd	w0, w0, w10, w11
      60: 53187dad     	lsr	w13, w13, #24
      64: 53187dce     	lsr	w14, w14, #24
      68: 53187c0f     	lsr	w15, w0, #24
      6c: 0b4c602c     	add	w12, w1, w12, lsr #24
      70: 0b0d05a1     	add	w1, w13, w13, lsl #1
      74: 0b0201e2     	add	w2, w15, w2
      78: 0b010042     	add	w2, w2, w1
      7c: 0b0e0442     	add	w2, w2, w14, lsl #1
      80: 0b0c0842     	add	w2, w2, w12, lsl #2
      84: 0b0d018c     	add	w12, w12, w13
      88: 0b0f01cf     	add	w15, w14, w15
      8c: 0b0f0181     	add	w1, w12, w15
      90: 51001063     	sub	w3, w3, #0x4
      94: 17ffffec     	b	0x44 <ltmp0+0x44>
      98: 6b1f007f     	cmp	w3, wzr
      9c: 540000c0     	b.eq	0xb4 <ltmp0+0xb4>
      a0: 1b041400     	madd	w0, w0, w4, w5
      a4: 0b406021     	add	w1, w1, w0, lsr #24
      a8: 0b020022     	add	w2, w1, w2
      ac: 51000463     	sub	w3, w3, #0x1
      b0: 17fffffa     	b	0x98 <ltmp0+0x98>
      b4: 2a0203e0     	mov	w0, w2
      b8: d65f03c0     	ret
