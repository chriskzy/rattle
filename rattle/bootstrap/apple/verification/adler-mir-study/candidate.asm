
adler.o:	file format mach-o arm64

Disassembly of section __TEXT,__text:

0000000000000000 <ltmp0>:
       0: 2a0003eb     	mov	w11, w0
       4: 2a0103ea     	mov	w10, w1
       8: 2a0203e8     	mov	w8, w2
       c: 2a0303e9     	mov	w9, w3
      10: 528cc1ac     	mov	w12, #0x660d            ; =26125
      14: 72a0032c     	movk	w12, #0x19, lsl #16
      18: 529e6bed     	mov	w13, #0xf35f            ; =62303
      1c: 72a78dcd     	movk	w13, #0x3c6e, lsl #16
      20: 6b1f013f     	cmp	w9, wzr
      24: 540000c0     	b.eq	0x3c <ltmp0+0x3c>
      28: 1b0c356b     	madd	w11, w11, w12, w13
      2c: 0b4b614a     	add	w10, w10, w11, lsr #24
      30: 0b080148     	add	w8, w10, w8
      34: 51000529     	sub	w9, w9, #0x1
      38: 17fffffa     	b	0x20 <ltmp0+0x20>
      3c: 2a0803e0     	mov	w0, w8
      40: d65f03c0     	ret
